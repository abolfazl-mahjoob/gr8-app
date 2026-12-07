# Native API contract

This versioned projection contains only learner identity operations and the models needed by those operations. No deployment address is included. The full service contract is maintained by the backend. Do not edit the projection independently or extend its scope without contract review.

Run `bash tools/verify_sdk.sh` with the pinned Flutter SDK, Java 11 or later and Python 3.10 or later. This generates a disposable Dart/Dio package with OpenAPI Generator 7.28.0, resolves its separately locked dependencies, builds serializers, analyzes and compiles the result, and exercises the six operations against a synthetic loopback server. A successful probe is contract compatibility evidence, not live API or session-storage acceptance. The application must supply an explicit HTTPS endpoint when integrating the package.
