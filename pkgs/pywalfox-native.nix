{
  lib,
  python3Packages,
  fetchFromGitHub,
}:

python3Packages.buildPythonApplication rec {
  pname = "pywalfox";
  version = "2.9.0";
  format = "setuptools";

  src = fetchFromGitHub {
    owner = "Frewacom";
    repo = "pywalfox-native";
    rev = "v${version}";
    hash = "sha256-8qMDwK4TgMqtGVGUnH3hyoyVlR3cQv28i7O4de+iuqU=";
  };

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
