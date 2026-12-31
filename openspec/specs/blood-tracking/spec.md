# blood-tracking Specification

## Purpose

Keep Bloodbinder buildable while its language changes: one pinned version for all normal work, and early knowledge of what the next one breaks.

## Requirements

### Requirement: One pinned version
The project's checks and releases SHALL use exactly the Blood version that the repository pins, verified by a checksum in the repository.

#### Scenario: Pins disagree
- **WHEN** the version in the workspace file differs from the one in the container file
- **THEN** the checks fail and name both files

#### Scenario: Changed download
- **WHEN** the downloaded archive does not have the pinned checksum
- **THEN** the environment is not built

### Requirement: Automatic trial of new releases
A scheduled job SHALL look for a newer Blood release at least once a day and run all of the project's checks with it.

#### Scenario: New release
- **WHEN** a newer release than the pinned one exists and was not tried before
- **THEN** the job migrates a copy of the source with Blood's own tool, runs the checks, builds the documentation site and compares it with the site built by the pinned version

#### Scenario: No new release
- **WHEN** the newest release is the pinned one
- **THEN** the job ends successfully without building

### Requirement: A different site is a result of its own
When all checks pass with a release but the documentation site differs from the one of the pinned version, the trial SHALL report the names of the files that differ. This SHALL be neither a failure nor a success.

#### Scenario: One page differs
- **WHEN** the program built with the new release writes one page of the documentation site in another way
- **THEN** the issue for that version says that the site differs and names this file, with the version, its checksum and a link to the log

#### Scenario: The same site
- **WHEN** both programs write the same files with the same bytes
- **THEN** the trial succeeds

### Requirement: A failed trial is visible and harmless
A failed trial SHALL open or update one issue for that Blood version, with the failed step, the first error and a link to the log. It SHALL NOT change the pin, the main branch or the result of normal checks.

#### Scenario: Breaking release
- **WHEN** the newest release refuses the project's source
- **THEN** one issue exists for that version, and changes can still be checked and merged with the pinned version

### Requirement: The pin moves by review
The pinned version SHALL change only in a commit that contains the whole migration and passes all checks with the new version.

#### Scenario: Successful trial
- **WHEN** a trial succeeds
- **THEN** the job records the version and its checksum as ready, and the pin stays as it is until somebody commits the change

### Requirement: The trial runs locally
The same trial SHALL run on a developer's machine with one command and without access to the repository's hosting service.

#### Scenario: Trying a version
- **WHEN** a developer runs the trial for a given version
- **THEN** it performs the same steps on a copy, leaves the working tree unchanged and prints the result
