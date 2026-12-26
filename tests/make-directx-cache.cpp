// Stores data in the Windows DirectX cache the way a game does, using the software renderer.
// Lets the Disk Cleanup test check that a real cache is emptied.
#include <windows.h>
#include <d3d12.h>
#include <dxgi1_6.h>

int main() {
    IDXGIFactory4* factory;
    IDXGIAdapter* adapter;
    ID3D12Device9* device;
    if (FAILED(CreateDXGIFactory1(IID_PPV_ARGS(&factory)))) return 1;
    if (FAILED(factory->EnumWarpAdapter(IID_PPV_ARGS(&adapter)))) return 2;
    if (FAILED(D3D12CreateDevice(adapter, D3D_FEATURE_LEVEL_11_0, IID_PPV_ARGS(&device)))) return 3;

    D3D12_SHADER_CACHE_SESSION_DESC desc = {};
    desc.Identifier = {0x12345678, 1, 2, {1, 2, 3, 4, 5, 6, 7, 8}};
    desc.Mode = D3D12_SHADER_CACHE_MODE_DISK;
    desc.MaximumValueFileSizeBytes = 1 << 24;
    desc.Version = 1;
    ID3D12ShaderCacheSession* session;
    if (FAILED(device->CreateShaderCacheSession(&desc, IID_PPV_ARGS(&session)))) return 4;

    static char value[100000];
    for (int key = 0; key < 20; key++) {
        if (FAILED(session->StoreValue(&key, sizeof key, value, sizeof value))) return 5;
    }
    session->Release();
    device->Release();
    return 0;
}
