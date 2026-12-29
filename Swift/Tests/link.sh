#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p ../build
xcrun swiftc -module-cache-path "$PWD/../build/modules" -parse-as-library Sources/{Alerts,Link,KeyArchive,Monitor,History,Strings,Tuya,Updates}.swift Tests/LinkTests.swift -o ../build/link-tests
../build/link-tests "$@"
