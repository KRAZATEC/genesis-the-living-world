# Dependency and license audit

The [lock](tools/bootstrap/dependencies.json) covers the required Windows editor and templates and optional packages. Native builds use [SCons 4.11.1](https://pypi.org/project/SCons/4.11.1/) under MIT, pinned by [wheel hash](native/build-requirements.txt). Godot supplies GDScript, Jolt, navigation, noise and renderer libraries in its standard binaries. Graphics checks require a suitable Windows driver. No .NET SDK required.

| Component | Source and terms | Use and obligations |
|---|---|---|
| Godot 4.7.2-stable | [MIT](https://godotengine.org/license/) and [bundled notices](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt) | Local editor and Windows x64 templates. Include [copyright and license](https://github.com/godotengine/godot/blob/4.7.2-stable/LICENSE.txt) and applicable bundled attributions before distributing any build. |
| godot-cpp 10.0.1-stable | [MIT and API selection](https://github.com/godotengine/godot-cpp/tree/10.0.1-stable) | Opt-in Windows x64 native kernel. Retain its [MIT notice](native/GODOT_CPP_LICENSE.md) with the DLLs. |
| Terrain3D v1.1.0-stable | [MIT and source](https://github.com/TokisanGames/Terrain3D/tree/v1.1.0-stable) | Disabled. Desktop candidate. Review included assets, binaries, transitive terms and platform exports before adoption. |

PowerShell, Git, Python, Visual Studio tools and Blender are host tools only. The preview uses Godot's bundled default font and [original procedural content](content/manifest.json), including runtime terrain, foliage, water, creature meshes, camera choreography and synthesized ambience. The three [original GLBs](content/creatures.json) were authored with Blender 5.3.1. No external models or recordings included. No public project license selected. Local probe outputs are excluded from Git and are not approved for distribution. Re-audit all optional packages before installation.
