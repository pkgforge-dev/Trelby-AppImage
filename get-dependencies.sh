#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	docbook-xsl       \
	python            \
	python-build      \
	python-installer  \
	python-lxml       \
	python-reportlab  \
	python-setuptools \
	python-wheel      \
	python-wxpython   \
	shared-mime-info

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-common --prefer-nano

# Comment this out if you need an AUR package
#make-aur-package PACKAGENAME

# If the application needs to be manually built that has to be done down here

# the app is hardcoded to compile the doc file using /usr/share/sgml/docbook
# but on archlinux that is in /usr/share/xml/docbook
mkdir -p /usr/share/sgml
ln -s /usr/share/xml/docbook /usr/share/sgml

echo "Building Trelby..."
echo "---------------------------------------------------------------"
REPO="https://github.com/trelby/trelby"
VERSION="$(git ls-remote --tags --refs --sort="v:refname" "$REPO" |
	sed 's|.*refs/tags/||' |
	grep -E '^v?[0-9]+(\.[0-9]+)*$' |
	tail -n1)"
git clone --depth 1 --branch "$VERSION" "$REPO" ./trelby
echo "$VERSION" > ~/version

cd ./trelby
make
python -m build --wheel --no-isolation
python -m installer --destdir=/ dist/*.whl
cd ..

rm -rf /usr/lib/python*/site-packages/tests
install -Dm644 ./trelby/trelby/resources/trelby.desktop \
	/usr/share/applications/trelby.desktop
install -Dm644 ./trelby/trelby/resources/icon256.png \
	/usr/share/trelby/resources/icon256.png
install -Dm644 ./trelby/trelby/trelby.1.gz \
	/usr/share/man/man1/trelby.1.gz
install -Dm644 ./trelby.xml /usr/share/mime/packages/trelby.xml
update-mime-database /usr/share/mime

# for some reason when xvfb-run is used in quick-sharun the app somehow
# ends up dlopening mesa, which makes no sense at all, this does not happen when
# deploying locally, and I can reproduce the issue once I try with xvfb-run
pacman -Rdd --noconfirm mesa

# if you also have to make nightly releases check for DEVEL_RELEASE = 1
#
# if [ "${DEVEL_RELEASE-}" = 1 ]; then
# 	nightly build steps
# else
# 	regular build steps
# fi
