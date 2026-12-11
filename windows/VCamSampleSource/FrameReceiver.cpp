#include "pch.h"
#include "FrameReceiver.h"

#pragma comment(lib, "ws2_32")
#pragma comment(lib, "dnsapi")

#define IPADCAM_DEFAULT_PORT 8081
#define IPADCAM_SERVICE L"_ipadcam._tcp.local"
#define IPADCAM_MAX_FRAME (16 * 1024 * 1024)

void FrameReceiver::Start()
{
	if (_thread.joinable())
		return;

	_stop = false;
	_thread = std::thread([this] { Run(); });
}

void FrameReceiver::Stop()
{
	_stop = true;
	auto s = _socket.exchange(INVALID_SOCKET);
	if (s != INVALID_SOCKET)
	{
		shutdown(s, SD_BOTH);
		closesocket(s);
	}

	if (_thread.joinable())
	{
		_thread.join();
	}
}

wil::com_ptr_nothrow<IWICBitmap> FrameReceiver::GetLatest(ULONGLONG maxAgeMs)
{
	std::lock_guard<std::mutex> guard(_lock);
	if (!_latest || GetTickCount64() - _latestTick > maxAgeMs)
		return nullptr;

	return _latest;
}

std::wstring FrameReceiver::GetStatus()
{
	std::lock_guard<std::mutex> guard(_lock);
	return _status;
}

void FrameReceiver::SetStatus(const std::wstring& status)
{
	std::lock_guard<std::mutex> guard(_lock);
	_status = status;
}

bool FrameReceiver::SleepInterruptible(DWORD ms)
{
	for (DWORD waited = 0; waited < ms; waited += 100)
	{
		if (_stop)
			return false;

		Sleep(100);
	}
	return !_stop;
}

void FrameReceiver::Run()
{
	auto hrCo = CoInitializeEx(nullptr, COINIT_MULTITHREADED);
	WSADATA wsa{};
	WSAStartup(MAKEWORD(2, 2), &wsa);
	CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&_wic));

	std::string lastHost;
	USHORT lastPort = IPADCAM_DEFAULT_PORT;
	while (!_stop)
	{
		std::string host;
		USHORT port = IPADCAM_DEFAULT_PORT;
		if (ReadHostOverride(host, port) || Discover(host, port))
		{
			lastHost = host;
			lastPort = port;
		}
		else if (!lastHost.empty())
		{
			host = lastHost;
			port = lastPort;
		}

		if (!host.empty())
		{
			StreamFrom(host, port);
		}
		else
		{
			SetStatus(L"iPad non trovato.\nApri Dongled Cam sull'iPad e tocca il pulsante webcam.");
		}

		if (!SleepInterruptible(1000))
			break;
	}

	_wic.reset();
	WSACleanup();
	if (SUCCEEDED(hrCo))
	{
		CoUninitialize();
	}
}

bool FrameReceiver::ReadHostOverride(std::string& host, USHORT& port)
{
	wchar_t value[256]{};
	DWORD size = sizeof(value);
	if (RegGetValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\iPadWebcam", L"Host", RRF_RT_REG_SZ, nullptr, value, &size) != ERROR_SUCCESS || !value[0])
		return false;

	char narrow[256]{};
	WideCharToMultiByte(CP_UTF8, 0, value, -1, narrow, sizeof(narrow), nullptr, nullptr);
	std::string text = narrow;
	auto colon = text.rfind(':');
	if (colon != std::string::npos && text.find(':') == colon)
	{
		port = (USHORT)atoi(text.substr(colon + 1).c_str());
		text = text.substr(0, colon);
	}
	host = text;
	return !host.empty();
}

struct BrowseContext
{
	HANDLE done;
	std::string host;
	USHORT port = IPADCAM_DEFAULT_PORT;
	std::wstring target;
};

static void WINAPI BrowseCallback(DWORD status, PVOID context, PDNS_RECORD records)
{
	auto ctx = (BrowseContext*)context;
	if (status == ERROR_SUCCESS && records)
	{
		for (auto r = records; r; r = r->pNext)
		{
			if (r->wType == DNS_TYPE_SRV)
			{
				ctx->port = r->Data.SRV.wPort;
				if (r->Data.SRV.pNameTarget)
				{
					ctx->target = r->Data.SRV.pNameTarget;
				}
			}
			else if (r->wType == DNS_TYPE_A && ctx->host.empty())
			{
				IN_ADDR addr{};
				addr.S_un.S_addr = r->Data.A.IpAddress;
				char text[INET_ADDRSTRLEN]{};
				inet_ntop(AF_INET, &addr, text, sizeof(text));
				ctx->host = text;
			}
		}
		DnsRecordListFree(records, DnsFreeRecordList);
	}

	if (!ctx->host.empty() || !ctx->target.empty())
	{
		SetEvent(ctx->done);
	}
}

bool FrameReceiver::Discover(std::string& host, USHORT& port)
{
	BrowseContext ctx{};
	ctx.done = CreateEventW(nullptr, TRUE, FALSE, nullptr);
	if (!ctx.done)
		return false;

	DNS_SERVICE_BROWSE_REQUEST request{};
	request.Version = DNS_QUERY_REQUEST_VERSION1;
	request.InterfaceIndex = 0;
	request.QueryName = IPADCAM_SERVICE;
	request.pBrowseCallback = BrowseCallback;
	request.pQueryContext = &ctx;

	DNS_SERVICE_CANCEL cancel{};
	auto status = DnsServiceBrowse(&request, &cancel);
	if (status == DNS_REQUEST_PENDING)
	{
		WaitForSingleObject(ctx.done, 3000);
		DnsServiceBrowseCancel(&cancel);
		Sleep(50); // let a late callback finish before ctx goes out of scope
	}
	CloseHandle(ctx.done);

	if (ctx.host.empty() && !ctx.target.empty())
	{
		// resolve the .local host name (Windows resolves mDNS names natively)
		char target[256]{};
		WideCharToMultiByte(CP_UTF8, 0, ctx.target.c_str(), -1, target, sizeof(target), nullptr, nullptr);
		addrinfo hints{};
		hints.ai_family = AF_INET;
		hints.ai_socktype = SOCK_STREAM;
		addrinfo* result = nullptr;
		if (getaddrinfo(target, nullptr, &hints, &result) == 0 && result)
		{
			char text[INET_ADDRSTRLEN]{};
			inet_ntop(AF_INET, &((sockaddr_in*)result->ai_addr)->sin_addr, text, sizeof(text));
			ctx.host = text;
			freeaddrinfo(result);
		}
	}

	if (ctx.host.empty())
		return false;

	host = ctx.host;
	port = ctx.port ? ctx.port : (USHORT)IPADCAM_DEFAULT_PORT;
	return true;
}

static bool RecvAll(SOCKET s, BYTE* buffer, int size)
{
	int got = 0;
	while (got < size)
	{
		auto n = recv(s, (char*)buffer + got, size - got, 0);
		if (n <= 0)
			return false;

		got += n;
	}
	return true;
}

void FrameReceiver::StreamFrom(const std::string& host, USHORT port)
{
	addrinfo hints{};
	hints.ai_family = AF_INET;
	hints.ai_socktype = SOCK_STREAM;
	addrinfo* result = nullptr;
	auto portText = std::to_string(port);
	if (getaddrinfo(host.c_str(), portText.c_str(), &hints, &result) != 0 || !result)
		return;

	auto s = socket(result->ai_family, result->ai_socktype, result->ai_protocol);
	if (s == INVALID_SOCKET)
	{
		freeaddrinfo(result);
		return;
	}

	DWORD timeout = 5000;
	setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, (const char*)&timeout, sizeof(timeout));
	setsockopt(s, SOL_SOCKET, SO_SNDTIMEO, (const char*)&timeout, sizeof(timeout));
	BOOL noDelay = TRUE;
	setsockopt(s, IPPROTO_TCP, TCP_NODELAY, (const char*)&noDelay, sizeof(noDelay));
	_socket = s;

	auto connected = connect(s, result->ai_addr, (int)result->ai_addrlen) == 0;
	freeaddrinfo(result);
	if (!connected || _stop)
	{
		if (_socket.exchange(INVALID_SOCKET) != INVALID_SOCKET)
		{
			closesocket(s);
		}
		return;
	}

	SetStatus(L"Collegamento all'iPad…");
	std::string request = "GET /raw HTTP/1.1\r\nHost: " + host + "\r\nConnection: close\r\n\r\n";
	send(s, request.c_str(), (int)request.size(), 0);

	// skip HTTP headers
	std::string header;
	char c;
	while (header.size() < 8192 && recv(s, &c, 1, 0) == 1)
	{
		header += c;
		if (header.size() >= 4 && header.compare(header.size() - 4, 4, "\r\n\r\n") == 0)
			break;
	}

	if (header.find(" 200 ") != std::string::npos)
	{
		std::vector<BYTE> frame;
		while (!_stop)
		{
			BYTE sizeBytes[4];
			if (!RecvAll(s, sizeBytes, 4))
				break;

			UINT size = (sizeBytes[0] << 24) | (sizeBytes[1] << 16) | (sizeBytes[2] << 8) | sizeBytes[3];
			if (!size || size > IPADCAM_MAX_FRAME)
				break;

			frame.resize(size);
			if (!RecvAll(s, frame.data(), (int)size))
				break;

			Decode(frame.data(), size);
		}
	}

	SetStatus(L"Connessione con l'iPad persa, riprovo…");
	if (_socket.exchange(INVALID_SOCKET) != INVALID_SOCKET)
	{
		closesocket(s);
	}
}

HRESULT FrameReceiver::Decode(const BYTE* data, UINT size)
{
	RETURN_HR_IF_NULL(E_FAIL, _wic);

	wil::com_ptr_nothrow<IWICStream> stream;
	RETURN_IF_FAILED(_wic->CreateStream(&stream));
	RETURN_IF_FAILED(stream->InitializeFromMemory(const_cast<BYTE*>(data), size));

	wil::com_ptr_nothrow<IWICBitmapDecoder> decoder;
	RETURN_IF_FAILED(_wic->CreateDecoderFromStream(stream.get(), nullptr, WICDecodeMetadataCacheOnDemand, &decoder));

	wil::com_ptr_nothrow<IWICBitmapFrameDecode> frame;
	RETURN_IF_FAILED(decoder->GetFrame(0, &frame));

	wil::com_ptr_nothrow<IWICFormatConverter> converter;
	RETURN_IF_FAILED(_wic->CreateFormatConverter(&converter));
	RETURN_IF_FAILED(converter->Initialize(frame.get(), GUID_WICPixelFormat32bppPBGRA, WICBitmapDitherTypeNone, nullptr, 0, WICBitmapPaletteTypeCustom));

	// copy into memory so the bitmap no longer depends on the frame buffer
	wil::com_ptr_nothrow<IWICBitmap> bitmap;
	RETURN_IF_FAILED(_wic->CreateBitmapFromSource(converter.get(), WICBitmapCacheOnLoad, &bitmap));

	std::lock_guard<std::mutex> guard(_lock);
	_latest = bitmap;
	_latestTick = GetTickCount64();
	_status.clear();
	return S_OK;
}
