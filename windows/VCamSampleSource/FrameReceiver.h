#pragma once

// Receives JPEG frames from the iPad (Dongled Cam app, endpoint /raw on port 8081)
// and keeps the latest one decoded as a 32bpp PBGRA WIC bitmap.
// The iPad is found automatically over Bonjour/mDNS (_ipadcam._tcp.local);
// HKLM\SOFTWARE\iPadWebcam "Host" (e.g. "192.168.1.50" or "192.168.1.50:8081") overrides discovery.
class FrameReceiver
{
	std::thread _thread;
	std::atomic<bool> _stop{ false };
	std::atomic<SOCKET> _socket{ INVALID_SOCKET };
	std::mutex _lock;
	wil::com_ptr_nothrow<IWICBitmap> _latest;
	ULONGLONG _latestTick = 0;
	std::wstring _status = L"Ricerca dell'iPad…";
	wil::com_ptr_nothrow<IWICImagingFactory> _wic;

	void Run();
	bool Discover(std::string& host, USHORT& port);
	bool ReadHostOverride(std::string& host, USHORT& port);
	void StreamFrom(const std::string& host, USHORT port);
	HRESULT Decode(const BYTE* data, UINT size);
	void SetStatus(const std::wstring& status);
	bool SleepInterruptible(DWORD ms);

public:
	~FrameReceiver() { Stop(); }
	void Start();
	void Stop();
	// returns the latest frame if it is not older than maxAgeMs
	wil::com_ptr_nothrow<IWICBitmap> GetLatest(ULONGLONG maxAgeMs);
	std::wstring GetStatus();
};
