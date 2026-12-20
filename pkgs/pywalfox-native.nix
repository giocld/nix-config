{
  lib,
  python3Packages,
  src,
}:

python3Packages.buildPythonApplication rec {
  pname = "pywalfox";
  version = "2.9.0";
  format = "setuptools";

  inherit src;

  # The setup.py reads README.md and imports pywalfox.config for the version.
  doCheck = false;
  pythonImportsCheck = [ "pywalfox" ];

  meta = {
    description = "Native messaging host for the Pywalfox browser extension";
    homepage = "https://github.com/Frewacom/pywalfox-native";
    license = lib.licenses.mpl20;
    maintainers = [ ];
    mainProgram = "pywalfox";
    platforms = lib.platforms.linux;
  };
}
