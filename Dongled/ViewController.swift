//
//  ViewController.swift
//  Dongled
//
//  Created by Charles Sheppa on 9/6/23.
//

import UIKit
import AVFoundation

final class ViewController: UIViewController, CaptureManagerDelegate {
    
    private enum StatusText {
        static let cameraDisabled = NSLocalizedString("status.camera.disabled", comment: "Message shown when camera permission is denied.")
        static let scanningHardware = NSLocalizedString("status.scanning.hardware", comment: "Status while searching for capture hardware.")
        static let scanningSilent = NSLocalizedString("status.scanning.silent", comment: "Status while searching when microphone permission is denied.")
        static let connecting = NSLocalizedString("status.connecting", comment: "Status text while connecting to the selected device.")
    }
    
    // MARK: - IBOutlets
    
    @IBOutlet weak var noDeviceLabel: UILabel!
    @IBOutlet weak var coverView: UIView!
    @IBOutlet weak var activityIndicator: UIActivityIndicatorView!
    
    // MARK: - Properties
    
    private let captureManager = CaptureManager()
    private let webcam = WebcamStreamer()
    private let webcamButton = UIButton(type: .system)
    private let webcamLabel = UILabel()
    private var webcamLabelTimer: Timer?
    private var webcamButtonFadeTimer: Timer?
    private let batteryView = UIView()
    private let batteryIcon = UIImageView()
    private let batteryLabel = UILabel()
    private var lastBatteryState: UIDevice.BatteryState = .unknown
    private static let webcamEnabledKey = "webcamEnabled"
    private var trackedDeviceIDs = Set<String>()
    private var needsSessionRestart = false

    // MARK: - Properties (Chrome Auto-Hide - Mac only)
    private var chromeHideTimer: Timer?
    private var isCursorHidden = false
    private let chromeHideDelay: TimeInterval = 3.0
    private var displayAwakeToken: (any NSObjectProtocol)?
    
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var prefersStatusBarHidden: Bool { isStatusBarHidden }
    
    private var isStatusBarHidden = false {
        didSet {
            DispatchQueue.main.async {
                self.setNeedsStatusBarAppearanceUpdate()
            }
        }
    }
    
    // MARK: - Lifecycle
    // Initial setup for UI handling
    override func viewDidLoad() {
        super.viewDidLoad()
        captureManager.delegate = self
        view.backgroundColor = .black
        registerNotifications()
        setupWebcamUI()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        setupChromeAutoHide()  // Mac only; requires a key window in order to perform appearance modifications.
    }

    // Keep the preview layer sized to the view through window resize (Mac) and rotation (iPad)
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        captureManager.layoutPreview(in: view)
    }
    
    // MARK: - Notification Registration
    // Subscribes to device and app state notifications
    private func registerNotifications() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(handleDeviceConnected), name: .AVCaptureDeviceWasConnected, object: nil)
        center.addObserver(self, selector: #selector(handleDeviceDisconnected), name: .AVCaptureDeviceWasDisconnected, object: nil)
        center.addObserver(self, selector: #selector(handleDidEnterBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        center.addObserver(self, selector: #selector(handleAppDidBecomeActive), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    // MARK: - Notification Handlers
    // We want to start a new capture queue anytime the app reloads, so we launch it here not in viewDidLoad
    @objc private func handleAppDidBecomeActive() {
        let state = UIApplication.shared.applicationState
        print("Lifecycle: didBecomeActive (appState: \(state))")
        let hasValidSession = captureManager.hasValidSession
        if needsSessionRestart {
            print("Forcing capture restart after background suspension.")
            showChrome(forceTitlebarVisible: true)
            resetCursorHideTimer()
            needsSessionRestart = false
            captureManager.authorizeCapture(from: self)
        } else if case .scanning = captureManager.state {
            captureManager.authorizeCapture(from: self)
        } else if !hasValidSession {
            captureManager.authorizeCapture(from: self)
        } else {
            print("Capture session already active. Skipping re-boot.")
        }
        webcam.resumeIfNeeded()
    }
    
    // Passes background event to stop capture manager queue
    @objc private func handleDidEnterBackground() {
        print("Lifecycle: didEnterBackground")
        needsSessionRestart = true
        captureManager.teardownSession()
    }
    
    // Starts capture session if app active when device connects
    @objc private func handleDeviceConnected(notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let appState = UIApplication.shared.applicationState
            guard appState == .active else {
                print("Device connected while app state \(appState). Deferring until foreground.")
                self.needsSessionRestart = true
                return
            }
            guard let device = notification.object as? AVCaptureDevice,
                  device.deviceType == .external else { return }
            
            if self.captureManager.isRunningOnMac() {
                let id = device.uniqueID
                guard !self.trackedDeviceIDs.contains(id) else {
                    print("Duplicate connect notification ignored for device \(id)")
                    return
                }
                print("Found New Device: \(device.localizedName) | id: \(id)")
                self.trackedDeviceIDs.insert(id)
            } else {
                print("Found New Device (iPad mode): \(device.localizedName)")
            }
            
            self.captureManager.authorizeCapture(from: self)
        }
    }
    
    // Passes teardown event to capture manager
    @objc private func handleDeviceDisconnected(notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let state = UIApplication.shared.applicationState
            guard state != .background else {
                print("Skipping device disconnect handling while app in background.")
                return
            }
            guard let device = notification.object as? AVCaptureDevice,
                  device.deviceType == .external else { return }
            
            if self.captureManager.isRunningOnMac() {
                let id = device.uniqueID
                guard self.trackedDeviceIDs.contains(id) else {
                    print("Ignoring untracked device disconnect: \(id)")
                    return
                }
                
                print("Device disconnected: \(device.localizedName) [modelID: \(device.modelID)]")
                self.trackedDeviceIDs.remove(id)
                
                if self.trackedDeviceIDs.isEmpty {
                    self.captureManager.teardownSession()
                } else {
                    print("Other devices remain. Prompting user to reselect.")
                }
                self.captureManager.setupCaptureSessionMacOS(from: self)
            } else {
                print("Device disconnected (iPad mode): \(device.localizedName)")
                self.captureManager.teardownSession()
            }
        }
    }
    
    // MARK: - UI State Management
    
    enum UIState {
        case scanning, connecting, active
    }

    /// Keeps the display awake while capture is active.
    private func setKeepDisplayAwake(_ awake: Bool) {
        if captureManager.isRunningOnMac() {
            if awake {
                guard displayAwakeToken == nil else { return }
                displayAwakeToken = ProcessInfo.processInfo.beginActivity(
                    options: [.idleDisplaySleepDisabled, .userInitiated],
                    reason: "Capturing video from external device"
                )
            } else if let token = displayAwakeToken {
                ProcessInfo.processInfo.endActivity(token)
                displayAwakeToken = nil
            }
        } else {
            UIApplication.shared.isIdleTimerDisabled = awake
        }
    }

    // Updates the UI for the given state
    func updateUI(for state: UIState) {
        DispatchQueue.main.async {
            switch state {
            case .scanning:
                self.isStatusBarHidden = false
                self.setKeepDisplayAwake(false)
                self.coverView.isHidden = false
                self.noDeviceLabel.isHidden = false

                self.cancelCursorHideTimer()

                let camStatus = AVCaptureDevice.authorizationStatus(for: .video)
                let micStatus = AVCaptureDevice.authorizationStatus(for: .audio)
                
                if camStatus != .authorized {
                    self.noDeviceLabel.text = StatusText.cameraDisabled
                    self.activityIndicator.isHidden = true
                } else if micStatus == .authorized {
                    self.noDeviceLabel.text = StatusText.scanningHardware
                    self.activityIndicator.isHidden = false
                } else {
                    self.noDeviceLabel.text = StatusText.scanningSilent
                    self.activityIndicator.isHidden = false
                }
                
            case .connecting:
                self.isStatusBarHidden = false
                self.setKeepDisplayAwake(false)
                self.coverView.isHidden = false
                self.noDeviceLabel.isHidden = false
                self.noDeviceLabel.text = StatusText.connecting
                self.activityIndicator.isHidden = false

                self.cancelCursorHideTimer()

            case .active:
                self.isStatusBarHidden = true
                self.setKeepDisplayAwake(true)
                self.coverView.isHidden = true
                self.noDeviceLabel.isHidden = true
                self.activityIndicator.isHidden = true

                self.resetCursorHideTimer()
            }
        }
    }
    
    // MARK: - CaptureManagerDelegate
    // Receives capture state updates and attaches preview if active
    func captureManager(_ manager: CaptureManager, didUpdate state: CaptureManager.State) {
        switch state {
        case .scanning:
            updateUI(for: .scanning)
        case .connecting:
            updateUI(for: .connecting)
        case .active(let connectedDeviceIDs):
            if captureManager.isRunningOnMac() {
                connectedDeviceIDs.forEach { trackedDeviceIDs.update(with: $0) }
            }

            captureManager.attachPreview(to: self.view)
            /// Tiny delay to give the layer time to finish flipping over
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                self.updateUI(for: .active)
            }
        }
    }
    
    // MARK: - Cleanup
    
    // Unsubscribes from notification observers
    deinit {
        print("ViewController deinitialized")
        NotificationCenter.default.removeObserver(self)
    }
}


// MARK: - (Chrome Auto-Hide - Mac only)
extension ViewController: UIPointerInteractionDelegate {

    // Installs hover tracking and styles the titlebar to overlay the video
    fileprivate func setupChromeAutoHide() {
        guard captureManager.isRunningOnMac() else { return }

        let hover = UIHoverGestureRecognizer(target: self, action: #selector(handleHover(_:)))
        view.addGestureRecognizer(hover)

        let pointerInteraction = UIPointerInteraction(delegate: self)
        view.addInteraction(pointerInteraction)

        /// Style the titlebar to overlay the video rather than sit above it
        guard let nsWindow = sharedKeyWindow else { return }

        kvcSetIfSupported(nsWindow, "titlebarAppearsTransparent", true)

        /// OR in NSWindow.StyleMask.fullSizeContentView (1 << 15)
        if nsWindow.responds(to: NSSelectorFromString("styleMask")),
           let styleMask = nsWindow.value(forKey: "styleMask") as? UInt {
            kvcSetIfSupported(nsWindow, "styleMask", styleMask | (1 << 15))
        }

        /// NSTitlebarSeparatorStyle.none = 1
        kvcSetIfSupported(nsWindow, "titlebarSeparatorStyle", 1)

        /// Hide the app name; only the window buttons take part in chrome show/hide
        /// (NSWindow.TitleVisibility: 0 = visible, 1 = hidden)
        kvcSetIfSupported(nsWindow, "titleVisibility", 1)
    }

    // Shows the chrome and restarts the hide countdown on pointer movement
    @objc private func handleHover(_ recognizer: UIHoverGestureRecognizer) {
        switch recognizer.state {
        case .changed:
            showChrome()
            resetCursorHideTimer()
        default:
            break
        }
    }

    // Restarts the countdown to hide the chrome
    fileprivate func resetCursorHideTimer() {
        guard captureManager.isRunningOnMac() else { return }
        chromeHideTimer?.invalidate()
        chromeHideTimer = Timer.scheduledTimer(withTimeInterval: chromeHideDelay, repeats: false) { [weak self] _ in
            self?.hideChrome()
        }
    }

    // Stops the hide countdown and shows the chrome
    fileprivate func cancelCursorHideTimer() {
        guard captureManager.isRunningOnMac() else { return }
        chromeHideTimer?.invalidate()
        chromeHideTimer = nil
        showChrome()
    }

    // Hides the cursor and window buttons
    private func hideChrome() {
        guard !isCursorHidden else { return }
        isCursorHidden = true
        view.interactions
            .compactMap { $0 as? UIPointerInteraction }
            .forEach { $0.invalidate() }
        setTitlebarHidden(true)
    }

    // Restores the cursor and window buttons
    private func showChrome(forceTitlebarVisible: Bool = false) {
        guard captureManager.isRunningOnMac() else { return }
        if forceTitlebarVisible, !isCursorHidden {
            setTitlebarHidden(false)
            return
        }

        guard isCursorHidden else { return }
        isCursorHidden = false
        view.interactions
            .compactMap { $0 as? UIPointerInteraction }
            .forEach { $0.invalidate() }
        setTitlebarHidden(false)
    }

    // UIPointerInteractionDelegate: hides the pointer while the chrome is hidden
    func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion) -> UIPointerStyle? {
        return isCursorHidden ? .hidden() : nil
    }

    // Toggles the window buttons; the app title stays hidden permanently
    private func setTitlebarHidden(_ hidden: Bool) {
        guard let nsWindow = sharedKeyWindow else { return }
        kvcSetIfSupported(nsWindow, "titleVisibility", 1)

        let buttonSel = NSSelectorFromString("standardWindowButton:")
        guard nsWindow.responds(to: buttonSel) else { return }

        typealias ButtonIMP = @convention(c) (NSObject, Selector, Int) -> NSObject?
        let imp = nsWindow.method(for: buttonSel)
        let buttonFunc = unsafeBitCast(imp, to: ButtonIMP.self)

        /// The value space (0...2) is a set representing the NSWindowButtons
        for buttonType in 0...2 {
            if let button = buttonFunc(nsWindow, buttonSel, buttonType) {
                kvcSetIfSupported(button, "hidden", hidden)
            }
        }
    }

    // MARK: - AppKit Helpers

    /// Find the AppKit key window and double check if it is a genuine NSWindow before we try to edit the chrome via KVC
    private var sharedKeyWindow: NSObject? {
        guard let nsApp = NSClassFromString("NSApplication") as? NSObject.Type,
              nsApp.responds(to: NSSelectorFromString("sharedApplication")),
              let sharedApp = nsApp.value(forKeyPath: "sharedApplication") as? NSObject,
              sharedApp.responds(to: NSSelectorFromString("keyWindow")),
              let nsWindow = sharedApp.value(forKey: "keyWindow") as? NSObject,
              let windowClass = NSClassFromString("NSWindow"),
              nsWindow.isKind(of: windowClass) else { return nil }
        return nsWindow
    }

    /// Sets a value via KVC only if the target implements the matching setter
    private func kvcSetIfSupported(_ target: NSObject, _ key: String, _ value: Any) {
        let setter = NSSelectorFromString("set\(key.prefix(1).uppercased())\(key.dropFirst()):")
        guard target.responds(to: setter) else {
            print("Chrome: target does not respond to \(key); skipping.")
            return
        }
        target.setValue(value, forKey: key)
    }
}


// MARK: - Webcam (built-in camera streamed to the PC)
extension ViewController {

    fileprivate func setupWebcamUI() {
        guard !captureManager.isRunningOnMac() else { return }

        let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold)
        webcamButton.setImage(UIImage(systemName: "web.camera", withConfiguration: config), for: .normal)
        webcamButton.tintColor = .white
        webcamButton.backgroundColor = UIColor(white: 0.1, alpha: 0.75)
        webcamButton.layer.cornerRadius = 26
        webcamButton.translatesAutoresizingMaskIntoConstraints = false
        webcamButton.accessibilityLabel = "Webcam"
        webcamButton.addTarget(self, action: #selector(toggleWebcam), for: .touchUpInside)
        /// Tap toggles the webcam; long press opens the settings menu
        webcamButton.showsMenuAsPrimaryAction = false
        webcamButton.menu = UIMenu(children: [
            UIDeferredMenuElement.uncached { [weak self] completion in
                completion(self?.webcamMenuElements() ?? [])
            }
        ])
        webcamButton.addAction(UIAction { [weak self] _ in self?.refreshWebcamButton() }, for: .menuActionTriggered)
        view.addSubview(webcamButton)

        webcamLabel.textColor = .white
        webcamLabel.font = .systemFont(ofSize: 14, weight: .medium)
        webcamLabel.backgroundColor = UIColor(white: 0.1, alpha: 0.75)
        webcamLabel.layer.cornerRadius = 10
        webcamLabel.layer.masksToBounds = true
        webcamLabel.textAlignment = .center
        webcamLabel.numberOfLines = 2
        webcamLabel.alpha = 0
        webcamLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webcamLabel)

        setupBatteryIndicator()

        NSLayoutConstraint.activate([
            webcamButton.widthAnchor.constraint(equalToConstant: 52),
            webcamButton.heightAnchor.constraint(equalToConstant: 52),
            webcamButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            webcamButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            batteryView.trailingAnchor.constraint(equalTo: webcamButton.leadingAnchor, constant: -10),
            batteryView.centerYAnchor.constraint(equalTo: webcamButton.centerYAnchor),
            batteryView.heightAnchor.constraint(equalToConstant: 36),
            webcamLabel.trailingAnchor.constraint(equalTo: batteryView.leadingAnchor, constant: -10),
            webcamLabel.centerYAnchor.constraint(equalTo: webcamButton.centerYAnchor),
            webcamLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 36),
            webcamLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 420),
        ])

        // Tapping anywhere on the picture shows the button again
        let tap = UITapGestureRecognizer(target: self, action: #selector(revealWebcamButton))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)

        webcam.host = captureManager
        webcam.onStatus = { [weak self] text in self?.showWebcamStatus(text) }
        if UserDefaults.standard.bool(forKey: Self.webcamEnabledKey) {
            webcam.start()
        }
        refreshWebcamButton()
    }

    @objc fileprivate func toggleWebcam() {
        if webcam.wantsRunning {
            webcam.stop()
        } else {
            webcam.start()
        }
        UserDefaults.standard.set(webcam.wantsRunning, forKey: Self.webcamEnabledKey)
        refreshWebcamButton()
    }

    // MARK: Battery indicator
    // With the capture card in the only USB-C port the iPad may not be charging: show it at a glance.

    fileprivate func setupBatteryIndicator() {
        batteryView.backgroundColor = UIColor(white: 0.1, alpha: 0.75)
        batteryView.layer.cornerRadius = 18
        batteryView.translatesAutoresizingMaskIntoConstraints = false
        batteryView.isUserInteractionEnabled = false
        batteryView.isAccessibilityElement = true

        batteryIcon.contentMode = .scaleAspectFit
        batteryIcon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        batteryLabel.font = .monospacedDigitSystemFont(ofSize: 14, weight: .semibold)
        batteryLabel.textColor = .white

        let stack = UIStackView(arrangedSubviews: [batteryIcon, batteryLabel])
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        batteryView.addSubview(stack)
        view.addSubview(batteryView)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: batteryView.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: batteryView.trailingAnchor, constant: -12),
            stack.centerYAnchor.constraint(equalTo: batteryView.centerYAnchor),
        ])

        UIDevice.current.isBatteryMonitoringEnabled = true
        for name in [UIDevice.batteryStateDidChangeNotification, UIDevice.batteryLevelDidChangeNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.updateBatteryIndicator()
            }
        }
        updateBatteryIndicator()
    }

    fileprivate func updateBatteryIndicator() {
        let device = UIDevice.current
        let level = device.batteryLevel
        let percent = level >= 0 ? Int((level * 100).rounded()) : nil
        let percentText = percent.map { "\($0)%" } ?? "--"

        let symbol: String
        let color: UIColor
        let state: String
        switch device.batteryState {
        case .charging:
            symbol = "battery.100percent.bolt"
            color = .systemGreen
            state = "In carica"
        case .full:
            symbol = "battery.100percent.bolt"
            color = .systemGreen
            state = "Carica completa"
        case .unplugged:
            let p = percent ?? 100
            symbol = p <= 10 ? "battery.0percent" : p <= 35 ? "battery.25percent" : p <= 60 ? "battery.50percent" : p <= 85 ? "battery.75percent" : "battery.100percent"
            color = p <= 20 ? .systemRed : .white
            state = "Non in carica"
        default:
            symbol = "battery.100percent"
            color = .white
            state = "Batteria"
        }
        batteryIcon.image = UIImage(systemName: symbol)
        batteryIcon.tintColor = color
        batteryLabel.text = percentText
        batteryLabel.textColor = color == .white ? .white : color
        batteryView.accessibilityLabel = "\(state), \(percentText)"

        /// Charging stopped (e.g. capture card swapped for a non pass-through cable): tell the user
        if device.batteryState == .unplugged, lastBatteryState == .charging || lastBatteryState == .full {
            showWebcamStatus("Batteria non in carica (\(percentText))")
        }
        lastBatteryState = device.batteryState
    }

    // MARK: Settings menu

    fileprivate func webcamMenuElements() -> [UIMenuElement] {
        let settings = webcam.settings
        let camera = webcam.currentCamera

        func choice<T: Equatable>(_ title: String, _ value: T, _ current: T, _ apply: @escaping (inout WebcamSettings, T) -> Void) -> UIAction {
            UIAction(title: title, state: value == current ? .on : .off) { [weak self] _ in
                self?.webcam.update { apply(&$0, value) }
            }
        }

        // Camera
        let cameras = WebcamStreamer.availableCameras().map { device in
            UIAction(title: device.localizedName,
                     image: UIImage(systemName: device.position == .front ? "person.crop.square" : "camera"),
                     state: device.uniqueID == camera?.uniqueID ? .on : .off) { [weak self] _ in
                self?.webcam.update { $0.cameraID = device.uniqueID }
            }
        }
        let cameraMenu = UIMenu(title: "Fotocamera", subtitle: camera?.localizedName,
                                image: UIImage(systemName: "camera.rotate"), children: cameras)

        // Resolution (only sizes the current camera can deliver)
        let shortSides = Set((camera?.formats ?? []).map { f -> Int in
            let d = CMVideoFormatDescriptionGetDimensions(f.formatDescription)
            return Int(min(d.width, d.height))
        })
        let resolutions: [(String, Int)] = [("720p", 720), ("1080p", 1080), ("1440p", 1440), ("4K", 2160)]
            .filter { shortSides.isEmpty || shortSides.contains($0.1) }
        let resolutionMenu = UIMenu(title: "Risoluzione", subtitle: resolutions.first { $0.1 == settings.height }?.0 ?? "\(settings.height)p",
                                    image: UIImage(systemName: "aspectratio"),
                                    children: resolutions.map { choice($0.0, $0.1, settings.height) { $0.height = $1 } })

        // Frame rate (up to what the camera supports)
        let maxFps = (camera?.formats ?? []).flatMap(\.videoSupportedFrameRateRanges).map(\.maxFrameRate).max() ?? 60
        let rates = [15, 24, 25, 30, 60].filter { Double($0) <= maxFps + 0.01 }
        let fpsMenu = UIMenu(title: "Fotogrammi al secondo", subtitle: "\(settings.fps) fps",
                             image: UIImage(systemName: "speedometer"),
                             children: rates.map { choice("\($0) fps", $0, settings.fps) { $0.fps = $1 } })

        // JPEG quality / bandwidth
        let qualities: [(String, Double)] = [("Bassa (meno Wi‑Fi)", 0.5), ("Media", 0.75), ("Alta", 0.9)]
        let qualityMenu = UIMenu(title: "Qualità immagine", subtitle: qualities.first { $0.1 == settings.quality }?.0,
                                 image: UIImage(systemName: "photo"),
                                 children: qualities.map { choice($0.0, $0.1, settings.quality) { $0.quality = $1 } })

        // Zoom
        let maxZoom = Double(camera?.activeFormat.videoMaxZoomFactor ?? 4)
        let zooms = [1.0, 1.5, 2.0, 3.0].filter { $0 <= maxZoom }
        let zoomMenu = UIMenu(title: "Zoom", subtitle: String(format: "%g×", settings.zoom),
                              image: UIImage(systemName: "plus.magnifyingglass"),
                              children: zooms.map { choice(String(format: "%g×", $0), $0, settings.zoom) { $0.zoom = $1 } })

        let mirror = UIAction(title: "Immagine a specchio", image: UIImage(systemName: "arrow.left.and.right.righttriangle.left.righttriangle.right"),
                              state: settings.mirror ? .on : .off) { [weak self] _ in
            self?.webcam.update { $0.mirror.toggle() }
        }

        var options: [UIMenuElement] = [cameraMenu, resolutionMenu, fpsMenu, qualityMenu, zoomMenu, mirror]

        // Apple video effects
        var effects: [UIMenuElement] = []
        if camera?.formats.contains(where: \.isCenterStageSupported) == true {
            effects.append(UIAction(title: "Center Stage (inquadratura automatica)", image: UIImage(systemName: "person.crop.rectangle"),
                                    state: AVCaptureDevice.isCenterStageEnabled ? .on : .off) { [weak self] _ in
                AVCaptureDevice.centerStageControlMode = .cooperative
                AVCaptureDevice.isCenterStageEnabled.toggle()
                self?.webcam.restartCamera()
            })
        }
        effects.append(UIAction(title: "Sfocatura, luce studio e altri effetti…",
                                subtitle: AVCaptureDevice.isPortraitEffectEnabled ? "Sfocatura attiva" : "Centro di Controllo",
                                image: UIImage(systemName: "camera.filters")) { [weak self] _ in
            AVCaptureDevice.showSystemUserInterface(.videoEffects)
            /// Formats that support the chosen effect are picked on the next start
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self?.webcam.restartCamera() }
        })
        if let camera, camera.canPerformReactionEffects, camera.availableReactionTypes.count > 0 {
            let names: [AVCaptureReactionType: String] = [
                .thumbsUp: "👍 Pollice su", .thumbsDown: "👎 Pollice giù", .balloons: "🎈 Palloncini",
                .heart: "❤️ Cuore", .fireworks: "🎆 Fuochi d'artificio", .rain: "🌧️ Pioggia",
                .confetti: "🎉 Coriandoli", .lasers: "✨ Laser",
            ]
            let reactions = camera.availableReactionTypes.sorted { $0.rawValue < $1.rawValue }.map { type in
                UIAction(title: names[type] ?? type.rawValue) { [weak camera] _ in camera?.performEffect(for: type) }
            }
            effects.append(UIMenu(title: "Reazioni", image: UIImage(systemName: "hand.thumbsup"), children: reactions))
        }
        options.append(UIMenu(title: "Effetti video Apple", image: UIImage(systemName: "wand.and.stars"), children: effects))

        let address = "\(WebcamStreamer.localIPAddress() ?? "iPad"):\(WebcamStreamer.port)"
        let header = UIMenu(title: webcam.wantsRunning ? "Webcam accesa • \(address)" : "Webcam spenta", options: .displayInline, children: [
            UIAction(title: webcam.wantsRunning ? "Spegni webcam" : "Accendi webcam",
                     image: UIImage(systemName: webcam.wantsRunning ? "video.slash" : "video"),
                     attributes: webcam.wantsRunning ? .destructive : []) { [weak self] _ in
                self?.toggleWebcam()
            }
        ])
        return [header, UIMenu(options: .displayInline, children: options)]
    }

    @objc fileprivate func revealWebcamButton() {
        refreshWebcamButton()
    }

    fileprivate func refreshWebcamButton() {
        webcamButton.backgroundColor = webcam.wantsRunning
            ? UIColor(red: 0.85, green: 0.15, blue: 0.15, alpha: 0.85)
            : UIColor(white: 0.1, alpha: 0.75)
        view.bringSubviewToFront(webcamButton)
        view.bringSubviewToFront(batteryView)
        view.bringSubviewToFront(webcamLabel)
        UIView.animate(withDuration: 0.2) {
            self.webcamButton.alpha = 1
            self.batteryView.alpha = 1
        }
        webcamButtonFadeTimer?.invalidate()
        webcamButtonFadeTimer = Timer.scheduledTimer(withTimeInterval: 4, repeats: false) { [weak self] _ in
            UIView.animate(withDuration: 0.6) {
                self?.webcamButton.alpha = 0.12
                /// Unplugged stays a bit more visible so it gets noticed
                self?.batteryView.alpha = UIDevice.current.batteryState == .unplugged ? 0.45 : 0.12
            }
        }
    }

    fileprivate func showWebcamStatus(_ text: String) {
        webcamLabel.text = "  \(text)  "
        view.bringSubviewToFront(webcamLabel)
        UIView.animate(withDuration: 0.2) { self.webcamLabel.alpha = 1 }
        refreshWebcamButton()
        webcamLabelTimer?.invalidate()
        webcamLabelTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
            UIView.animate(withDuration: 0.6) { self?.webcamLabel.alpha = 0 }
        }
    }
}
