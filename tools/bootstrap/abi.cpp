#include "gdextension_interface.h"
#include <cstdio>

static void start(void *, GDExtensionInitializationLevel level) {
    if (level == GDEXTENSION_INITIALIZATION_SCENE) {
        std::puts("GENESIS_ABI_SCENE");
        std::fflush(stdout);
    }
}

static void stop(void *, GDExtensionInitializationLevel) {}

extern "C" __declspec(dllexport) GDExtensionBool genesis_init(
    GDExtensionInterfaceGetProcAddress, GDExtensionClassLibraryPtr,
    GDExtensionInitialization *init) {
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    init->userdata = nullptr;
    init->initialize = start;
    init->deinitialize = stop;
    return 1;
}
