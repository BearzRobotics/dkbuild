# freecad

FreeCAD 26.3 (calendar versions: 26.3 follows 1.1) with Qt 6 (PySide6), OpenCASCADE 7.9, Coin3D and VTK.

## History (newest first)

- 26.3 r4 (2026-12-28): -DFREECAD_USE_EXTERNAL_COIN_PIVY=ON. 26.3 carries Coin and pivy in src/3rdParty and builds them
  unless told otherwise (cMake/FreeCAD_Helpers/SetupCoin3D.cmake), so freecad-libs installed its own
  /usr/lib/libCoin.so.80 beside coin-libs' and provided so:libCoin.so.80 too: apk refused coin-libs and coin-devel next to
  freecad on the test machine. The recipe already built against coin-devel and python-pivy, and ran with python-pivy. The
  install step checks that no libCoin is left in the package. Not built.
