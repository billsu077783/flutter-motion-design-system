# M1-06 Gallery integration

M1-05B accepted by user on 2026-12-01; M1-05 closed at its agreed minimum scope. Gallery separates material engines, actual components, planned components and validation labs. Optical Surface is a reference lab, not a production component. Runtime Lab verified by user with probe engines only. Native platform and full operation validation remain outstanding.

M1-06 pending CI and visual acceptance. Gallery changes do not enter the package.

## Acceptance checks

Baseline 4942aa7: PR Validation 46624999708 and Pages Assembly 46624999701 succeeded; assembly log confirms PR head built and deploy job succeeded. Added catalog navigation tests at 390×844 and 1280×900, covering disabled planned entry, actual Runtime Lab route and return, and layout exceptions. New tests pending CI. Existing boundary and package content checks remain mandatory in PR Validation. Actual Glass and Button visual review and native device verification remain manual; no claim of full navigation or device coverage.
