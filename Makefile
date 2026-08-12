# UX dispatch only; logic lives in build.sh and tools/ (see bash rules).
.PHONY: install build clean

install:
	./build.sh

build:
	./build.sh --no-install

clean:
	rm -rf build darkreader/build app/Gloam/DerivedData
