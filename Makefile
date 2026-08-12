# UX dispatch only; logic lives in tools/ (see bash rules).
.PHONY: install build clean

install:
	./tools/build.sh

build:
	./tools/build.sh --no-install

clean:
	rm -rf build darkreader/build app/Gloam/DerivedData
