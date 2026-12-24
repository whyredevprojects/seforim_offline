#!/usr/bin/env bash
# Builds the example and checks its assets hold the books it lists and no other.
set -euo pipefail
cd "$(dirname "$0")/../example"
flutter build web
built=$(ls build/web/assets/packages/seforim_offline/books | sort)
listed=$(sed -n 's|^ *- packages/seforim_offline/books/\(.*\)/$|\1|p' pubspec.yaml | sort)
echo "Listed: "$listed
echo "Built:  "$built
[ -n "$listed" ] && [ "$built" = "$listed" ]
