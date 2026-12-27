#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
echo 'Arrange Flow and the desktop. Select the capture region in five seconds.'
sleep 5
screencapture -i -x docs/preview.png
