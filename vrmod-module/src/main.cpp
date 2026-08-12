#include <gmod/Interface.h>
#include <openvr/openvr.h>
#include <cstdio>
#include <cstring>
#include <cmath>
#include <cstdint>
#include <climits>
#include <cstdarg>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <Windows.h>
#include <shellapi.h>
#include <d3d9.h>
#include <d3d11.h>
#define PATH_MAX MAX_PATH
#else
#include <GL/gl.h>
#include <sys/mman.h>
#include <dlfcn.h>
#include <unistd.h>
#endif

static constexpr int   MAX_STR_LEN    = 256;
static constexpr int   MAX_ACTIONS    = 64;
static constexpr int   MAX_ACTIONSETS = 16;
static constexpr float PI_F           = 3.141592654f;
static constexpr int   VRMOD_VERSION  = 24;

enum EActionType {
    ActionType_Pose      = 439,
    ActionType_Vector1   = 708,
    ActionType_Vector2   = 709,
    ActionType_Boolean   = 736,
    ActionType_Skeleton  = 869,
    ActionType_Vibration = 974,
};

enum ELuaRefIndex {
    LuaRefIndex_EmptyTable,
    LuaRefIndex_PoseTable,
    LuaRefIndex_HmdPose,
    LuaRefIndex_ActionTable,
    LuaRefIndex_Max,
};

struct Action {
    vr::VRActionHandle_t handle  = 0;
    char                 fullname[MAX_STR_LEN] = {};
    int                  luaRefs[2] = {0, 0};
    char*                name    = nullptr;
    int                  type    = 0;
};

struct ActionSet {
    vr::VRActionSetHandle_t handle = 0;
    char                    name[MAX_STR_LEN] = {};
};

static vr::IVRSystem*          g_pSystem  = nullptr;
static vr::IVRInput*           g_pInput   = nullptr;
static vr::TrackedDevicePose_t g_poses[vr::k_unMaxTrackedDeviceCount];

static ActionSet               g_actionSets[MAX_ACTIONSETS];
static int                     g_actionSetCount = 0;
static vr::VRActiveActionSet_t g_activeActionSets[MAX_ACTIONSETS];
static int                     g_activeActionSetCount = 0;

static Action                  g_actions[MAX_ACTIONS];
static int                     g_actionCount = 0;

static char                    g_errorString[MAX_STR_LEN];

static vr::VRTextureBounds_t   g_textureBoundsLeft;
static vr::VRTextureBounds_t   g_textureBoundsRight;
static vr::Texture_t           g_vrTexture;

static int                     g_luaRefs[LuaRefIndex_Max];
static int                     g_luaRefCount = 0;

static char                    g_createTextureOrigBytes[14];

#ifdef _WIN32

using CreateInterfaceFn = void* (*)(const char* pName, int* pReturnCode);
using CreateTextureFn   = HRESULT(APIENTRY*)(
    IDirect3DDevice9*, UINT, UINT, UINT, DWORD,
    D3DFORMAT, D3DPOOL, IDirect3DTexture9**, HANDLE*);

static CreateTextureFn   g_createTexture  = nullptr;
static ID3D11Device*     g_d3d11Device    = nullptr;
static ID3D11Texture2D*  g_d3d11Texture   = nullptr;
static HANDLE            g_sharedTexture  = nullptr;
static IDirect3DDevice9* g_pD3D9Device    = nullptr;

static HRESULT APIENTRY CreateTextureHook(
    IDirect3DDevice9* pDevice, UINT w, UINT h, UINT levels, DWORD usage,
    D3DFORMAT format, D3DPOOL pool, IDirect3DTexture9** tex, HANDLE* shared_handle)
{
    if (!WriteProcessMemory(GetCurrentProcess(), g_createTexture,
                            g_createTextureOrigBytes, 14, nullptr))
        MessageBoxA(nullptr, "WriteProcessMemory failed", "VRMod", MB_OK);

    if (g_sharedTexture == nullptr) {
        shared_handle = &g_sharedTexture;
        pool = D3DPOOL_DEFAULT;
    }
    return g_createTexture(pDevice, w, h, levels, usage, format, pool, tex, shared_handle);
}

#else

struct COpenGLEntryPoints {
    void  ClearEntryPoints();
    uint64_t m_nTotalGLCycles, m_nTotalGLCalls;
    int   unknown1;
    int   unknown2;
    int   m_nOpenGLVersionMajor;
    int   m_nOpenGLVersionMinor;
    int   m_nOpenGLVersionPatch;
    bool  m_bHave_OpenGL;
    char* m_pGLDriverStrings[4];
    int   m_nDriverProvider;
    void* firstFunc;
};

using GL_GetProcAddressCallbackFunc_t = void* (*)(const char*, bool&, const bool, void*);
using GetOpenGLEntryPoints_t = COpenGLEntryPoints* (*)(GL_GetProcAddressCallbackFunc_t);
using glGenTextures_t        = void (*)(GLsizei, GLuint*);

static void*               g_createTexture = nullptr;
static GLuint              g_sharedTexture = GL_INVALID_VALUE;
static COpenGLEntryPoints* g_GL            = nullptr;

static void CreateTextureHook(GLsizei n, GLuint* textures) {
    std::memcpy(g_createTexture, g_createTextureOrigBytes, 14);
    reinterpret_cast<glGenTextures_t>(g_createTexture)(n, textures);
    g_sharedTexture = textures[0];
}

#endif

static inline void ThrowFormattedError(GarrysMod::Lua::ILuaBase* LUA,
                                       const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    vsnprintf(g_errorString, MAX_STR_LEN, fmt, args);
    va_end(args);
    LUA->ThrowError(g_errorString);
}

static void PushMatrixAsTable(GarrysMod::Lua::ILuaBase* LUA,
                              const float* mtx,
                              unsigned int rows, unsigned int cols) {
    LUA->CreateTable();
    for (unsigned int row = 0; row < rows; row++) {
        LUA->PushNumber(row + 1);
        LUA->CreateTable();
        for (unsigned int col = 0; col < cols; col++) {
            LUA->PushNumber(col + 1);
            LUA->PushNumber(mtx[row * cols + col]);
            LUA->SetTable(-3);
        }
        LUA->SetTable(-3);
    }
}

static void DecomposePose(const vr::TrackedDevicePose_t& pose,
                          Vector& pos, QAngle& ang,
                          Vector& vel, QAngle& angvel) {
    const auto& m = pose.mDeviceToAbsoluteTracking.m;

    pos.x = -m[2][3];
    pos.y = -m[0][3];
    pos.z =  m[1][3];

    ang.x = std::asin(m[1][2])            * (180.0f / PI_F);
    ang.y = std::atan2(m[0][2], m[2][2])  * (180.0f / PI_F);
    ang.z = std::atan2(-m[1][0], m[1][1]) * (180.0f / PI_F);

    vel.x = -pose.vVelocity.v[2];
    vel.y = -pose.vVelocity.v[0];
    vel.z =  pose.vVelocity.v[1];

    angvel.x = -pose.vAngularVelocity.v[2] * (180.0f / PI_F);
    angvel.y = -pose.vAngularVelocity.v[0] * (180.0f / PI_F);
    angvel.z =  pose.vAngularVelocity.v[1] * (180.0f / PI_F);
}

LUA_FUNCTION(GetVersion) {
    LUA->PushNumber(VRMOD_VERSION);
    return 1;
}

LUA_FUNCTION(IsHMDPresent) {
    LUA->PushBool(vr::VR_IsHmdPresent());
    return 1;
}

LUA_FUNCTION(Init) {
    if (g_pSystem != nullptr)
        LUA->ThrowError("Already initialized");

    vr::HmdError error = vr::VRInitError_None;
    g_pSystem = vr::VR_Init(&error, vr::VRApplication_Scene);
    if (error != vr::VRInitError_None)
        ThrowFormattedError(LUA, "VR_Init failed: %s",
                            vr::VR_GetVRInitErrorAsEnglishDescription(error));

    if (!vr::VRCompositor())
        LUA->ThrowError("VRCompositor failed");

    for (int i = 0; i < LuaRefIndex_Max; i++) {
        LUA->CreateTable();
        g_luaRefs[i] = LUA->ReferenceCreate();
        g_luaRefCount++;
    }

#ifdef _WIN32
    HMODULE hMod = GetModuleHandleA("shaderapidx9.dll");
    if (!hMod) LUA->ThrowError("GetModuleHandleA failed");

    auto CreateInterface = reinterpret_cast<CreateInterfaceFn>(
        GetProcAddress(hMod, "CreateInterface"));
    if (!CreateInterface) LUA->ThrowError("GetProcAddress failed");

# ifdef _WIN64
    auto fnAddr = reinterpret_cast<DWORD_PTR**>(
        CreateInterface("ShaderDevice001", nullptr))[0][5];
    g_pD3D9Device = *reinterpret_cast<IDirect3DDevice9**>(
        fnAddr + 8 + (*reinterpret_cast<DWORD_PTR*>(fnAddr + 3) & 0xFFFFFFFF));
# else
    g_pD3D9Device = **reinterpret_cast<IDirect3DDevice9***>(
        reinterpret_cast<DWORD_PTR**>(
            CreateInterface("ShaderDevice001", nullptr))[0][5] + 2);
# endif

    g_createTexture = reinterpret_cast<CreateTextureFn*>(
        *reinterpret_cast<void***>(g_pD3D9Device))[23];

#else
# ifdef __x86_64__
    void* lib = dlopen("libtogl_client.so", RTLD_NOW | RTLD_NOLOAD);
# else
    void* lib = dlopen("libtogl.so", RTLD_NOW | RTLD_NOLOAD);
# endif
    if (!lib) LUA->ThrowError("dlopen failed");

    auto GetOpenGLEntryPoints = reinterpret_cast<GetOpenGLEntryPoints_t>(
        dlsym(lib, "GetOpenGLEntryPoints"));
    if (!GetOpenGLEntryPoints) {
        dlclose(lib);
        LUA->ThrowError("dlsym failed");
    }

    g_GL = GetOpenGLEntryPoints(nullptr);
    dlclose(lib);

# ifdef __x86_64__
    g_createTexture = *(reinterpret_cast<void**>(&g_GL->firstFunc) + 50);
# else
    g_createTexture = *(reinterpret_cast<void**>(&g_GL->firstFunc) + 48);
# endif
#endif

    return 0;
}

LUA_FUNCTION(SetActionManifest) {
    const char* fileName = LUA->CheckString(1);

    char currentDir[PATH_MAX];
#ifdef _WIN32
    if (!GetCurrentDirectory(PATH_MAX, currentDir))
        LUA->ThrowError("GetCurrentDirectory failed");
#else
    if (!getcwd(currentDir, PATH_MAX))
        LUA->ThrowError("getcwd failed");
#endif

    char path[PATH_MAX];
    if (snprintf(path, PATH_MAX, "%s/garrysmod/data/%s", currentDir, fileName) >= PATH_MAX)
        LUA->ThrowError("Path too long");

    g_pInput = vr::VRInput();
    if (!g_pInput)
        LUA->ThrowError("VRInput() returned null");

    if (g_pInput->SetActionManifestPath(path) != vr::VRInputError_None)
        LUA->ThrowError("SetActionManifestPath failed");

    FILE* file = fopen(path, "r");
    if (!file)
        ThrowFormattedError(LUA, "Failed to open: %s", path);

    std::memset(g_actions, 0, sizeof(g_actions));
    g_actionCount = 0;

    char word[MAX_STR_LEN];
    char fmt1[MAX_STR_LEN], fmt2[MAX_STR_LEN];
    snprintf(fmt1, MAX_STR_LEN, "%%*[^\"]\"%%%d[^\"]\"", MAX_STR_LEN - 1);
    snprintf(fmt2, MAX_STR_LEN, "%%%d[^\"]\"",           MAX_STR_LEN - 1);

    while (fscanf(file, fmt1, word) == 1 && strcmp(word, "actions") != 0)
        ;

    while (fscanf(file, fmt2, word) == 1) {
        if (std::strchr(word, ']') != nullptr)
            break;

        if (strcmp(word, "name") == 0) {
            if (fscanf(file, fmt1, g_actions[g_actionCount].fullname) != 1)
                break;

            g_actions[g_actionCount].name = g_actions[g_actionCount].fullname;
            for (char* p = g_actions[g_actionCount].fullname; *p; p++) {
                if (*p == '/')
                    g_actions[g_actionCount].name = p + 1;
            }

            g_pInput->GetActionHandle(g_actions[g_actionCount].fullname,
                                      &g_actions[g_actionCount].handle);
        }

        if (strcmp(word, "type") == 0) {
            char typeStr[MAX_STR_LEN] = {};
            if (fscanf(file, fmt1, typeStr) != 1)
                break;

            g_actions[g_actionCount].type = 0;
            for (int i = 0; typeStr[i]; i++)
                g_actions[g_actionCount].type += typeStr[i];
        }

        if (g_actions[g_actionCount].fullname[0] && g_actions[g_actionCount].type) {
            for (int i = 0; i < 2; i++) {
                LUA->CreateTable();
                g_actions[g_actionCount].luaRefs[i] = LUA->ReferenceCreate();
            }
            g_actionCount++;
            if (g_actionCount >= MAX_ACTIONS) break;
        }
    }

    fclose(file);
    return 0;
}

LUA_FUNCTION(SetActiveActionSets) {
    g_activeActionSetCount = 0;

    for (int i = 0; i < MAX_ACTIONSETS; i++) {
        if (LUA->GetType(i + 1) != GarrysMod::Lua::Type::STRING)
            break;

        const char* actionSetName = LUA->CheckString(i + 1);

        int actionSetIndex = -1;
        for (int j = 0; j < g_actionSetCount; j++) {
            if (strcmp(actionSetName, g_actionSets[j].name) == 0) {
                actionSetIndex = j;
                break;
            }
        }

        if (actionSetIndex == -1) {
            if (g_actionSetCount >= MAX_ACTIONSETS) break;
            g_pInput->GetActionSetHandle(actionSetName,
                                         &g_actionSets[g_actionSetCount].handle);
            strncpy(g_actionSets[g_actionSetCount].name, actionSetName, MAX_STR_LEN - 1);
            g_actionSets[g_actionSetCount].name[MAX_STR_LEN - 1] = '\0';
            actionSetIndex = g_actionSetCount++;
        }

        g_activeActionSets[g_activeActionSetCount].ulActionSet =
            g_actionSets[actionSetIndex].handle;
        g_activeActionSetCount++;
    }

    return 0;
}

LUA_FUNCTION(GetDisplayInfo) {
    float fNearZ = static_cast<float>(LUA->CheckNumber(1));
    float fFarZ  = static_cast<float>(LUA->CheckNumber(2));

    uint32_t recommendedWidth = 0, recommendedHeight = 0;
    g_pSystem->GetRecommendedRenderTargetSize(&recommendedWidth, &recommendedHeight);

    auto projLeft       = g_pSystem->GetProjectionMatrix(vr::Eye_Left,  fNearZ, fFarZ);
    auto projRight      = g_pSystem->GetProjectionMatrix(vr::Eye_Right, fNearZ, fFarZ);
    auto transformLeft  = g_pSystem->GetEyeToHeadTransform(vr::Eye_Left);
    auto transformRight = g_pSystem->GetEyeToHeadTransform(vr::Eye_Right);

    LUA->CreateTable();

    PushMatrixAsTable(LUA, reinterpret_cast<float*>(&projLeft), 4, 4);
    LUA->SetField(-2, "ProjectionLeft");

    PushMatrixAsTable(LUA, reinterpret_cast<float*>(&projRight), 4, 4);
    LUA->SetField(-2, "ProjectionRight");

    PushMatrixAsTable(LUA, reinterpret_cast<float*>(&transformLeft), 3, 4);
    LUA->SetField(-2, "TransformLeft");

    PushMatrixAsTable(LUA, reinterpret_cast<float*>(&transformRight), 3, 4);
    LUA->SetField(-2, "TransformRight");

    LUA->PushNumber(recommendedWidth);
    LUA->SetField(-2, "RecommendedWidth");

    LUA->PushNumber(recommendedHeight);
    LUA->SetField(-2, "RecommendedHeight");

    return 1;
}

LUA_FUNCTION(UpdatePosesAndActions) {
    vr::VRCompositor()->WaitGetPoses(g_poses, vr::k_unMaxTrackedDeviceCount,
                                     nullptr, 0);
    g_pInput->UpdateActionState(g_activeActionSets,
                                sizeof(vr::VRActiveActionSet_t),
                                g_activeActionSetCount);
    return 0;
}

LUA_FUNCTION(GetPoses) {
    vr::InputPoseActionData_t poseActionData;

    LUA->ReferencePush(g_luaRefs[LuaRefIndex_PoseTable]);

    for (int i = -1; i < g_actionCount; i++) {
        vr::TrackedDevicePose_t pose;
        char* poseName;
        int   poseRef;

        if (i == -1) {
            pose     = g_poses[0];
            poseName = const_cast<char*>("hmd");
            poseRef  = g_luaRefs[LuaRefIndex_HmdPose];
        } else {
            if (g_actions[i].type != ActionType_Pose)
                continue;
            g_pInput->GetPoseActionDataRelativeToNow(
                g_actions[i].handle, vr::TrackingUniverseStanding, 0,
                &poseActionData, sizeof(poseActionData),
                vr::k_ulInvalidInputValueHandle);
            pose     = poseActionData.pose;
            poseName = g_actions[i].name;
            poseRef  = g_actions[i].luaRefs[0];
        }

        if (!pose.bPoseIsValid)
            continue;

        Vector pos, vel;
        QAngle ang, angvel;
        DecomposePose(pose, pos, ang, vel, angvel);

        LUA->ReferencePush(poseRef);
        LUA->PushVector(pos);    LUA->SetField(-2, "pos");
        LUA->PushVector(vel);    LUA->SetField(-2, "vel");
        LUA->PushAngle(ang);     LUA->SetField(-2, "ang");
        LUA->PushAngle(angvel);  LUA->SetField(-2, "angvel");
        LUA->SetField(-2, poseName);
    }

    return 1;
}

LUA_FUNCTION(GetActions) {
    vr::InputDigitalActionData_t  digitalActionData;
    vr::InputAnalogActionData_t   analogActionData;
    vr::VRSkeletalSummaryData_t   skeletalSummaryData;

    char* changedActionNames[MAX_ACTIONS];
    bool  changedActionStates[MAX_ACTIONS];
    int   changedActionCount = 0;

    LUA->ReferencePush(g_luaRefs[LuaRefIndex_ActionTable]);

    for (int i = 0; i < g_actionCount; i++) {
        switch (g_actions[i].type) {

        case ActionType_Boolean: {
            auto err = g_pInput->GetDigitalActionData(
                g_actions[i].handle, &digitalActionData,
                sizeof(digitalActionData), vr::k_ulInvalidInputValueHandle);
            bool state = (err == vr::VRInputError_None && digitalActionData.bState);
            LUA->PushBool(state);
            LUA->SetField(-2, g_actions[i].name);

            if (digitalActionData.bChanged) {
                changedActionNames[changedActionCount]  = g_actions[i].name;
                changedActionStates[changedActionCount] = digitalActionData.bState;
                changedActionCount++;
            }
            break;
        }

        case ActionType_Vector1: {
            g_pInput->GetAnalogActionData(
                g_actions[i].handle, &analogActionData,
                sizeof(analogActionData), vr::k_ulInvalidInputValueHandle);
            LUA->PushNumber(analogActionData.x);
            LUA->SetField(-2, g_actions[i].name);
            break;
        }

        case ActionType_Vector2: {
            LUA->ReferencePush(g_actions[i].luaRefs[0]);
            g_pInput->GetAnalogActionData(
                g_actions[i].handle, &analogActionData,
                sizeof(analogActionData), vr::k_ulInvalidInputValueHandle);
            LUA->PushNumber(analogActionData.x);
            LUA->SetField(-2, "x");
            LUA->PushNumber(analogActionData.y);
            LUA->SetField(-2, "y");
            LUA->SetField(-2, g_actions[i].name);
            break;
        }

        case ActionType_Skeleton: {
            g_pInput->GetSkeletalSummaryData(g_actions[i].handle,
                                             vr::VRSummaryType_FromDevice,
                                             &skeletalSummaryData);
            LUA->ReferencePush(g_actions[i].luaRefs[0]);
            LUA->ReferencePush(g_actions[i].luaRefs[1]);
            for (int j = 0; j < 5; j++) {
                LUA->PushNumber(j + 1);
                LUA->PushNumber(skeletalSummaryData.flFingerCurl[j]);
                LUA->SetTable(-3);
            }
            LUA->SetField(-2, "fingerCurls");
            LUA->SetField(-2, g_actions[i].name);
            break;
        }

        default:
            break;
        }
    }

    if (changedActionCount == 0) {
        LUA->ReferencePush(g_luaRefs[LuaRefIndex_EmptyTable]);
    } else {
        LUA->CreateTable();
        for (int i = 0; i < changedActionCount; i++) {
            LUA->PushBool(changedActionStates[i]);
            LUA->SetField(-2, changedActionNames[i]);
        }
    }

    return 2;
}

LUA_FUNCTION(ShareTextureBegin) {
    char patch[14] = {};
    patch[0] = '\x68';
    *reinterpret_cast<uint32_t*>(patch + 1) =
        static_cast<uint32_t>(reinterpret_cast<uintptr_t>(CreateTextureHook));
    patch[5] = '\xC3';

#if defined(_WIN64) || defined(__x86_64__)
    patch[5] = '\xC7';
    patch[6] = '\x44';
    patch[7] = '\x24';
    patch[8] = '\x04';
    *reinterpret_cast<uint32_t*>(patch + 9) =
        static_cast<uint32_t>(reinterpret_cast<uintptr_t>(CreateTextureHook) >> 32);
    patch[13] = '\xC3';
#endif

#ifdef _WIN32
    if (!ReadProcessMemory(GetCurrentProcess(), g_createTexture,
                           g_createTextureOrigBytes, 14, nullptr))
        LUA->ThrowError("ReadProcessMemory failed");
    if (!WriteProcessMemory(GetCurrentProcess(), g_createTexture, patch, 14, nullptr))
        LUA->ThrowError("WriteProcessMemory failed");
#else
    auto pageSize    = static_cast<size_t>(getpagesize());
    auto alignedAddr = reinterpret_cast<uintptr_t>(g_createTexture) & ~(pageSize - 1);
    if (mprotect(reinterpret_cast<void*>(alignedAddr), pageSize,
                 PROT_READ | PROT_WRITE | PROT_EXEC) == -1)
        LUA->ThrowError("mprotect failed");
    std::memcpy(g_createTextureOrigBytes, g_createTexture, 14);
    std::memcpy(g_createTexture, patch, 14);
#endif

    return 0;
}

LUA_FUNCTION(ShareTextureFinish) {
#ifdef _WIN32
    if (!g_sharedTexture)
        LUA->ThrowError("g_sharedTexture is null");

    HRESULT hr = D3D11CreateDevice(
        nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0,
        nullptr, 0, D3D11_SDK_VERSION,
        &g_d3d11Device, nullptr, nullptr);
    if (FAILED(hr))
        ThrowFormattedError(LUA, "D3D11CreateDevice failed (0x%08X)",
                            static_cast<unsigned>(hr));

    ID3D11Resource* res = nullptr;
    hr = g_d3d11Device->OpenSharedResource(
        g_sharedTexture, __uuidof(ID3D11Resource), reinterpret_cast<void**>(&res));
    if (FAILED(hr))
        ThrowFormattedError(LUA, "OpenSharedResource failed (0x%08X)",
                            static_cast<unsigned>(hr));

    hr = res->QueryInterface(__uuidof(ID3D11Texture2D),
                             reinterpret_cast<void**>(&g_d3d11Texture));
    res->Release();
    if (FAILED(hr))
        ThrowFormattedError(LUA, "QueryInterface failed (0x%08X)",
                            static_cast<unsigned>(hr));

    g_vrTexture.handle = g_d3d11Texture;
    g_vrTexture.eType  = vr::TextureType_DirectX;
#else
    if (g_sharedTexture == GL_INVALID_VALUE)
        LUA->ThrowError("g_sharedTexture is invalid");

    g_vrTexture.handle = reinterpret_cast<void*>(static_cast<uintptr_t>(g_sharedTexture));
    g_vrTexture.eType  = vr::TextureType_OpenGL;
#endif

    g_vrTexture.eColorSpace = vr::ColorSpace_Auto;
    return 0;
}

LUA_FUNCTION(SetSubmitTextureBounds) {
    g_textureBoundsLeft.uMin  = static_cast<float>(LUA->CheckNumber(1));
    g_textureBoundsLeft.vMin  = static_cast<float>(LUA->CheckNumber(2));
    g_textureBoundsLeft.uMax  = static_cast<float>(LUA->CheckNumber(3));
    g_textureBoundsLeft.vMax  = static_cast<float>(LUA->CheckNumber(4));
    g_textureBoundsRight.uMin = static_cast<float>(LUA->CheckNumber(5));
    g_textureBoundsRight.vMin = static_cast<float>(LUA->CheckNumber(6));
    g_textureBoundsRight.uMax = static_cast<float>(LUA->CheckNumber(7));
    g_textureBoundsRight.vMax = static_cast<float>(LUA->CheckNumber(8));
    return 0;
}

LUA_FUNCTION(SubmitSharedTexture) {
#ifdef _WIN32
    if (!g_d3d11Texture) return 0;

    IDirect3DQuery9* pEventQuery = nullptr;
    g_pD3D9Device->CreateQuery(D3DQUERYTYPE_EVENT, &pEventQuery);
    if (pEventQuery) {
        pEventQuery->Issue(D3DISSUE_END);
        while (pEventQuery->GetData(nullptr, 0, D3DGETDATA_FLUSH) != S_OK)
            ;
        pEventQuery->Release();
    }
#endif

    vr::VRCompositor()->Submit(vr::Eye_Left,  &g_vrTexture, &g_textureBoundsLeft);
    vr::VRCompositor()->Submit(vr::Eye_Right, &g_vrTexture, &g_textureBoundsRight);
    return 0;
}

LUA_FUNCTION(Shutdown) {
    if (g_pSystem) {
        vr::VR_Shutdown();
        g_pSystem = nullptr;
    }

    for (int i = 0; i < g_luaRefCount; i++)
        LUA->ReferenceFree(g_luaRefs[i]);
    g_luaRefCount = 0;

    for (int i = 0; i < g_actionCount; i++)
        for (int j = 0; j < 2; j++)
            LUA->ReferenceFree(g_actions[i].luaRefs[j]);
    g_actionCount          = 0;
    g_actionSetCount       = 0;
    g_activeActionSetCount = 0;

#ifdef _WIN32
    if (g_d3d11Device) {
        g_d3d11Device->Release();
        g_d3d11Device = nullptr;
    }
    g_d3d11Texture  = nullptr;
    g_pD3D9Device   = nullptr;
    g_sharedTexture = nullptr;
#else
    g_sharedTexture = GL_INVALID_VALUE;
#endif

    return 0;
}

LUA_FUNCTION(TriggerHaptic) {
    const char* actionName = LUA->CheckString(1);
    for (int i = 0; i < g_actionCount; i++) {
        if (strcmp(g_actions[i].name, actionName) == 0) {
            g_pInput->TriggerHapticVibrationAction(
                g_actions[i].handle,
                static_cast<float>(LUA->CheckNumber(2)),
                static_cast<float>(LUA->CheckNumber(3)),
                static_cast<float>(LUA->CheckNumber(4)),
                static_cast<float>(LUA->CheckNumber(5)),
                vr::k_ulInvalidInputValueHandle);
            break;
        }
    }
    return 0;
}

LUA_FUNCTION(GetTrackedDeviceNames) {
    LUA->CreateTable();
    int tableIndex = 1;
    char name[MAX_STR_LEN];
    for (unsigned i = 0; i < vr::k_unMaxTrackedDeviceCount; i++) {
        if (g_pSystem->GetStringTrackedDeviceProperty(
                i, vr::Prop_ControllerType_String, name, MAX_STR_LEN) > 1) {
            LUA->PushNumber(tableIndex);
            LUA->PushString(name);
            LUA->SetTable(-3);
            tableIndex++;
        }
    }
    return 1;
}

LUA_FUNCTION(RunInstaller) {
#ifdef _WIN32
    HWND activeWindow = GetActiveWindow();
    char path[PATH_MAX];
    char currentDir[PATH_MAX];
    GetCurrentDirectory(PATH_MAX, currentDir);
    snprintf(path, PATH_MAX, "%s\\vrmod_installer.bat", currentDir);
    snprintf(g_errorString, MAX_STR_LEN, "Run %s ?", path);
    if (MessageBoxA(activeWindow, g_errorString, "VRMod", MB_YESNO) == IDYES) {
        ShellExecuteA(nullptr, "open", path, nullptr, nullptr, SW_SHOW);
        if (activeWindow) ShowWindow(activeWindow, SW_MINIMIZE);
    }
#endif
    return 0;
}

GMOD_MODULE_OPEN() {
    LUA->PushSpecial(GarrysMod::Lua::SPECIAL_GLOB);
    LUA->GetField(-1, "vrmod");

    if (!LUA->IsType(-1, GarrysMod::Lua::Type::TABLE)) {
        LUA->Pop(1);
        LUA->CreateTable();
    }

    #define R(fn) LUA->PushCFunction(fn); LUA->SetField(-2, #fn)
    R(GetVersion);
    R(IsHMDPresent);
    R(Init);
    R(SetActionManifest);
    R(SetActiveActionSets);
    R(GetDisplayInfo);
    R(UpdatePosesAndActions);
    R(GetPoses);
    R(GetActions);
    R(ShareTextureBegin);
    R(ShareTextureFinish);
    R(SetSubmitTextureBounds);
    R(SubmitSharedTexture);
    R(Shutdown);
    R(TriggerHaptic);
    R(GetTrackedDeviceNames);
    R(RunInstaller);
    #undef R

    LUA->SetField(-2, "vrmod");
    return 0;
}

GMOD_MODULE_CLOSE() {
    return 0;
}
