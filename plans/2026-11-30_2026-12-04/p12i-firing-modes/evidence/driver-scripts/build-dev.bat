@echo off
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 5
set ROOT=D:\big-projects\hl
set SRC=%ROOT%\game\primext
set BLD=%ROOT%\.tools\build\primext-x64-dev12i
if "%VCPKG_ROOT%"=="" set VCPKG_ROOT=%SRC%\external\vcpkg
set VCPKG_DEFAULT_BINARY_CACHE=%ROOT%\.tools\vcpkg-cache
set VCPKG_OVERLAY_PORTS=
cmake -G Ninja -S "%SRC%" -B "%BLD%" -DCMAKE_BUILD_TYPE=RelWithDebInfo -DVCPKG_TARGET_TRIPLET=x64-windows-static -DGAMEDIR=tactical-force -DBUILD_GAME_LAUNCHER=OFF -DENABLE_PHYSX=ON -DBUILD_UTILS=OFF -DCMAKE_INSTALL_PREFIX="%ROOT%\.tools\p10a\dev-install" -DCMAKE_CXX_FLAGS="-DTF_DEV_TESTS" || exit /b 2
cmake --build "%BLD%" --target install || exit /b 3
echo DEV BUILD OK
