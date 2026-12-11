#include "framework.h"
#include "tools.h"
#include "VCamSample.h"

#define MAX_LOADSTRING 100

// 3cad447d-f283-4af4-a3b2-6f5363309f52
static GUID CLSID_VCam = { 0x8f3b5c2e,0x4d71,0x4a9b,{0x9e,0x26,0x1c,0x7d,0x0a,0x5b,0x3f,0x41} };

HINSTANCE _instance;
WCHAR _title[MAX_LOADSTRING];
WCHAR _windowClass[MAX_LOADSTRING];
wil::com_ptr_nothrow<IMFVirtualCamera> _vcam;
DWORD _vcamCookie;

ATOM MyRegisterClass(HINSTANCE hInstance);
HWND InitInstance(HINSTANCE, int);
LRESULT CALLBACK WndProc(HWND, UINT, WPARAM, LPARAM);
INT_PTR CALLBACK About(HWND, UINT, WPARAM, LPARAM);
HRESULT RegisterVirtualCamera();
HRESULT UnregisterVirtualCamera();

static bool HasArg(LPCWSTR cmdLine, LPCWSTR arg)
{
	return cmdLine && StrStrIW(cmdLine, arg) != nullptr;
}

int APIENTRY wWinMain(_In_ HINSTANCE hInstance, _In_opt_ HINSTANCE hPrevInstance, _In_ LPWSTR lpCmdLine, _In_ int nCmdShow)
{
	UNREFERENCED_PARAMETER(hPrevInstance);
	UNREFERENCED_PARAMETER(nCmdShow);
	_instance = hInstance;
	lstrcpyW(_title, L"iPad Webcam");

	// iPadWebcam.exe            -> registers the camera for all users (persists across reboots)
	// iPadWebcam.exe /remove    -> removes it
	// add /quiet to skip the message box
	auto remove = HasArg(lpCmdLine, L"/remove");
	auto quiet = HasArg(lpCmdLine, L"/quiet");

	winrt::init_apartment();
	auto hr = MFStartup(MF_VERSION);
	if (SUCCEEDED(hr))
	{
		hr = MFCreateVirtualCamera(
			MFVirtualCameraType_SoftwareCameraSource,
			MFVirtualCameraLifetime_System,
			MFVirtualCameraAccess_AllUsers,
			_title,
			GUID_ToStringW(CLSID_VCam).c_str(),
			nullptr,
			0,
			&_vcam);

		if (SUCCEEDED(hr))
		{
			hr = remove ? _vcam->Remove() : _vcam->Start(nullptr);
		}
		_vcam.reset();
		MFShutdown();
	}

	if (!quiet)
	{
		wchar_t text[1024];
		if (SUCCEEDED(hr))
		{
			lstrcpyW(text, remove ? L"La webcam \"iPad Webcam\" è stata rimossa." : L"La webcam \"iPad Webcam\" è installata.\nSelezionala in Zoom, Teams, Discord, Fotocamera di Windows, ecc.");
			MessageBoxW(nullptr, text, _title, MB_OK | MB_ICONINFORMATION);
		}
		else
		{
			wchar_t errorText[256]{};
			FormatMessageW(FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS, nullptr, hr, 0, errorText, _countof(errorText), nullptr);
			wsprintfW(text, L"Operazione non riuscita.\nServe Windows 11 ed esecuzione come amministratore.\n\nErrore 0x%08X: %s", hr, errorText);
			MessageBoxW(nullptr, text, _title, MB_OK | MB_ICONERROR);
		}
	}
	return SUCCEEDED(hr) ? 0 : 1;
}

ATOM MyRegisterClass(HINSTANCE instance)
{
	WNDCLASSEXW wcex{};
	wcex.cbSize = sizeof(WNDCLASSEX);
	wcex.style = CS_HREDRAW | CS_VREDRAW;
	wcex.lpfnWndProc = WndProc;
	wcex.hInstance = instance;
	wcex.hIcon = LoadIcon(instance, MAKEINTRESOURCE(IDI_VCAMSAMPLE));
	wcex.hCursor = LoadCursor(nullptr, IDC_ARROW);
	wcex.hbrBackground = (HBRUSH)(COLOR_WINDOW + 1);
	wcex.lpszMenuName = MAKEINTRESOURCEW(IDC_VCAMSAMPLE);
	wcex.lpszClassName = _windowClass;
	wcex.hIconSm = LoadIcon(wcex.hInstance, MAKEINTRESOURCE(IDI_SMALL));
	return RegisterClassExW(&wcex);
}

HWND InitInstance(HINSTANCE instance, int cmd)
{
	_instance = instance;
	auto hwnd = CreateWindowW(_windowClass, _title, WS_OVERLAPPEDWINDOW, 0, 0, 600, 400, nullptr, nullptr, instance, nullptr);
	if (!hwnd)
		return nullptr;

	CenterWindow(hwnd);
	ShowWindow(hwnd, cmd);
	UpdateWindow(hwnd);
	return hwnd;
}

LRESULT CALLBACK WndProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam)
{
	//#if _DEBUG
	//	if (message != WM_NCMOUSEMOVE && message != WM_MOUSEMOVE && message != WM_SETCURSOR && message != WM_NCHITTEST && message != WM_MOUSELEAVE &&
	//		message != WM_GETICON && message != WM_PAINT)
	//	{
	//		if (message == 147 || message == 148)
	//		{
	//			WINTRACE("msg:%u 0x%08X (%s)", message, message, WM_ToString(message).c_str());
	//		}
	//	}
	//#endif

	switch (message)
	{
	case WM_COMMAND:
	{
		auto wmId = LOWORD(wParam);
		switch (wmId)
		{
		case IDM_ABOUT:
			DialogBox(_instance, MAKEINTRESOURCE(IDD_ABOUTBOX), hwnd, About);
			break;

		case IDM_EXIT:
			DestroyWindow(hwnd);
			break;
		default:
			return DefWindowProc(hwnd, message, wParam, lParam);
		}
	}
	break;

	case WM_PAINT:
	{
		PAINTSTRUCT ps;
		auto hdc = BeginPaint(hwnd, &ps);
		// TODO: Add any drawing code that uses hdc here...
		EndPaint(hwnd, &ps);
	}
	break;

	case WM_DESTROY:
		PostQuitMessage(0);
		break;

	default:
		return DefWindowProc(hwnd, message, wParam, lParam);
	}
	return 0;
}

INT_PTR CALLBACK About(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam)
{
	UNREFERENCED_PARAMETER(lParam);
	switch (message)
	{
	case WM_INITDIALOG:
		return (INT_PTR)TRUE;

	case WM_COMMAND:
		if (LOWORD(wParam) == IDOK || LOWORD(wParam) == IDCANCEL)
		{
			EndDialog(hwnd, LOWORD(wParam));
			return (INT_PTR)TRUE;
		}
		break;
	}
	return (INT_PTR)FALSE;
}
