# python-wtforms

WTForms: form definitions, validation and rendering, with translations. Its hatch build hook (hatch_build.py) compiles the message catalogues with Babel, hence python-babel as a build tool. Needed by Flask-WTF (Lute). The optional email validator extra is not packaged (Lute does not use EmailField). Tests not run (`!check`): they need pytest and test-only packages that are not build tools here.

## History (newest first)

- 3.3.2 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for lute-v3. Not built.
