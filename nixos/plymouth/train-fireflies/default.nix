{
  runCommand,
  fetchurl,
  imagemagick,
}:
let
  train = fetchurl {
    url = "https://www.ghibli.jp/gallery/chihiro043.jpg";
    hash = "sha256-j8lEoUqRh+gu3Xw1/YUJP4Abi758J66oStBV1zotE1o=";
  };
in
runCommand "train-fireflies" { nativeBuildInputs = [ imagemagick ]; } ''
  dir="$out/share/plymouth/themes/train-fireflies"
  mkdir -p "$dir"
  magick ${train} \
    \( -size 1920x675 gradient:'rgba(11,23,24,0)-rgba(11,23,24,0.90)' \) \
    -gravity south -composite -strip "PNG24:$dir/train.png"
  cp ${./firefly.png} "$dir/firefly.png"
  cp ${./pill.png} "$dir/pill.png"
  cp ${./theme.script} "$dir/theme.script"
  cat > "$dir/train-fireflies.plymouth" <<THEME
  [Plymouth Theme]
  Name=Train across the water
  Description=Fireflies over the sea railway
  ModuleName=script

  [script]
  ImageDir=$dir
  ScriptFile=$dir/theme.script
  THEME
''
