// unit-test-spirv-interface-default-init-validation.cpp
//
// Loading a module that default-initializes an interface value must fail with E30521 before
// SPIR-V generation.

#include "../../source/core/slang-process.h"
#include "slang-com-ptr.h"
#include "slang.h"
#include "unit-test/slang-unit-test.h"

#include <stdlib.h>

using namespace Slang;

static int _writeEnvironmentVariable(const char* key, const char* val)
{
#ifdef _WIN32
    String var = String(key) + "=" + val;
    return _putenv(var.getBuffer());
#else
    return setenv(key, val, 1);
#endif
}

static int _unsetEnvironmentVariable(const char* key)
{
#ifdef _WIN32
    // On Windows, setting KEY= clears it for the process.
    String var = String(key) + "=";
    return _putenv(var.getBuffer());
#else
    return unsetenv(key);
#endif
}

struct ScopedEnvVar
{
    const char* key;
    bool hadOldValue = false;
    String oldValue;

    ScopedEnvVar(const char* inKey, const char* inVal)
        : key(inKey)
    {
#ifdef _WIN32
        char* v = nullptr;
        size_t len = 0;
        if (_dupenv_s(&v, &len, key) == 0 && v)
        {
            hadOldValue = true;
            oldValue = v;
            free(v);
        }
#else
        if (const char* v = getenv(key))
        {
            hadOldValue = true;
            oldValue = v;
        }
#endif
        _writeEnvironmentVariable(key, inVal);
    }

    ~ScopedEnvVar()
    {
        if (hadOldValue)
        {
            _writeEnvironmentVariable(key, oldValue.getBuffer());
        }
        else
        {
            _unsetEnvironmentVariable(key);
        }
    }
};

SLANG_UNIT_TEST(spirvInterfaceDefaultInitValidation)
{
    // Enable the built-in SPIR-V validation path in `slang-emit.cpp`.
    ScopedEnvVar validateSpirv("SLANG_RUN_SPIRV_VALIDATION", "1");

    ComPtr<slang::IGlobalSession> globalSession;
    SLANG_CHECK_ABORT(
        slang_createGlobalSession(SLANG_API_VERSION, globalSession.writeRef()) == SLANG_OK);

    slang::TargetDesc targetDesc = {};
    targetDesc.format = SLANG_SPIRV;
    targetDesc.profile = globalSession->findProfile("spirv_1_5");

    slang::CompilerOptionEntry compilerOptionEntries[1] = {};
    compilerOptionEntries[0].name = slang::CompilerOptionName::EmitSpirvDirectly;
    compilerOptionEntries[0].value.kind = slang::CompilerOptionValueKind::Int;
    compilerOptionEntries[0].value.intValue0 = 1;

    slang::SessionDesc sessionDesc = {};
    sessionDesc.targetCount = 1;
    sessionDesc.targets = &targetDesc;
    sessionDesc.compilerOptionEntryCount = 1;
    sessionDesc.compilerOptionEntries = compilerOptionEntries;

    ComPtr<slang::ISession> session;
    SLANG_CHECK_ABORT(globalSession->createSession(sessionDesc, session.writeRef()) == SLANG_OK);

    const char* source = R"SLANG(
        interface IHelper
        {
            int getVal();
        }

        struct HelperImpl1 : IHelper
        {
            int storedVal;
            int getVal() { return storedVal; }
        }

        IHelper test(int val)
        {
            IHelper ret = { };

            switch (val % 4)
            {
            case 0:
                ret = { HelperImpl1(val) };
                break;
            default:
                break;
            }

            return ret;
        }

        RWStructuredBuffer<int> gOutputBuffer;

        [numthreads(4, 1, 1)]
        void computeMain(uint3 dispatchThreadID : SV_DispatchThreadID)
        {
            uint tid = dispatchThreadID.x;
            IHelper helper = test(int(tid));
            int outputVal = helper.getVal();
            gOutputBuffer[tid] = outputVal;
        }
    )SLANG";

    ComPtr<slang::IBlob> diagnostics;
    auto module =
        session->loadModuleFromSourceString("m", "test.slang", source, diagnostics.writeRef());
    SLANG_CHECK(module == nullptr);
    SLANG_CHECK_ABORT(diagnostics != nullptr);

    UnownedStringSlice diagnosticText(
        (const char*)diagnostics->getBufferPointer(),
        diagnostics->getBufferSize());
    SLANG_CHECK(diagnosticText.indexOf(toSlice("E30521")) != -1);
}
