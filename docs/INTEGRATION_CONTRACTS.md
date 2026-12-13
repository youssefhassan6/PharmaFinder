# Integration Contracts

This document defines the technology-independent domain contracts that allow
the auth, medicine search, pharmacies, and reservations teams to work in
parallel. It defines models and responsibilities, not backend endpoints or a
backend technology.

## Shared conventions

### Types, IDs, and nullability

- `String` means a non-empty, opaque identifier or text value. IDs are compared
  for equality only; clients must not parse, generate, sort, or infer meaning
  from their format. The system that persists a record is authoritative for
  its ID.
- `int` means a whole number, `double` means a decimal number, `bool` means a
  boolean, and `DateTime` means an instant in time.
- A field marked **required** is non-null in the domain model. A field marked
  **optional** is nullable and must be absent/`null` when its value is unknown
  or not applicable. Do not use empty strings or sentinel values such as
  `"unknown"` to represent null.
- Domain models must not expose HTTP, database, Firebase, SDK, map-provider,
  or authentication-token types. Data models translate those representations
  at the repository boundary.
- `DateTime` values are UTC. Data sources normalize incoming timestamps to UTC;
  presentation converts them to the user’s locale only for display. Naive or
  timezone-less timestamps are invalid at the domain boundary.
- All model IDs are opaque `String` values. A reference such as `medicineId`
  is the ID of the related domain model, not an embedded object.

### Repository result vocabulary

Repository signatures use a small technology-independent vocabulary:

- `Result<T>` is either a successful `T` or a typed domain `Failure`; it never
  leaks a transport/database exception.
- `Page<T>` contains an ordered `items: List<T>` and an optional opaque
  `nextCursor: String`. A null cursor means there is no next page.
- `Stream<T>` means an observable sequence of domain values; a fake repository
  may implement it with an in-memory controller or a deterministic sequence.
- Query/filter/request types are owned by the consuming feature and must be
  immutable value objects. They are not backend request DTOs.

### Shared failure vocabulary

Repositories map infrastructure-specific failures to these technology-
independent categories before returning a `Result<T>`:

- `unauthenticated`: no authenticated session is available for a protected
  operation.
- `unauthorized`: a session exists, but it is not allowed to perform or read
  the requested operation.
- `notFound`: the requested medicine, pharmacy, branch, or reservation does
  not exist in the authoritative source.
- `validation`: the request or a domain value is malformed or violates a
  domain rule.
- `conflict`: the request conflicts with current authoritative state, such as
  an idempotency-key reuse with different payload or a reservation state that
  can no longer change.
- `network`: the client could not establish or maintain communication with the
  configured data source.
- `serviceUnavailable`: the source is reachable or known but cannot currently
  serve the operation.
- `staleAvailability`: an availability observation is too old to support the
  requested decision.

Repositories may attach a safe, user-presentable message and a feature-owned
diagnostic code, but must not expose raw transport status codes, database
errors, provider exceptions, credentials, or tokens. For example, a timeout
from a data source maps to `network`, an unavailable upstream maps to
`serviceUnavailable`, and a failed reservation stock check maps to `conflict`
or `staleAvailability` according to the authoritative response.

### Location

Location is represented by a technology-independent value object:

```text
Location {
  latitude: double   // required; inclusive range -90.0..90.0
  longitude: double  // required; inclusive range -180.0..180.0
}
```

Latitude and longitude use decimal degrees in the WGS84 convention. A location
does not include a map widget, provider-specific place ID, or a calculated
distance. A human-readable address is a separate optional string and is not a
substitute for coordinates.

### OpeningHours

`OpeningHours` is a domain value object for display and validation. It is
independent of `PharmacyBranch.isActive`.

```text
OpeningHours {
  timezone: String                         // required IANA timezone ID
  weeklyPeriods: Map<Weekday, List<OpeningPeriod>>  // required; may be empty
  specialDays: List<SpecialDayOverride>             // optional
}

OpeningPeriod {
  opensAt: LocalTime  // required, interpreted in OpeningHours.timezone
  closesAt: LocalTime // required; overnight meaning remains a product decision
}

SpecialDayOverride {
  date: LocalDate                 // required calendar date in branch timezone
  periods: List<OpeningPeriod>    // required; empty means closed that day
  label: String                   // optional display note
}
```

The structure of `OpeningHours`, `OpeningPeriod`, and
`SpecialDayOverride` is defined above. The exact semantics of overnight
periods, interpretation of holidays/special-day overrides, and timezone
display behavior remain product decisions. The IANA timezone identifier is
required so agreed local-time rules can be evaluated across daylight-saving
changes. Validation must enforce the rules agreed for those semantics,
including invalid ranges, overlapping periods, and invalid timezone IDs;
implementations must not silently choose an overnight or holiday policy that
has not been agreed. Display logic may render a localized label, but must not
change the domain periods.
`isActive` controls whether a branch participates in product operations;
opening-hours validation/display controls schedule information. Neither field
is a substitute for the other.

## Domain models

The following models are the shared contract. A feature may add private fields
inside its own data layer, but it must not require those fields from another
feature.

### 1. Medicine

Owned by `features/medicine_search`.

| Field | Type | Required? | Notes |
| --- | --- | --- | --- |
| `id` | `String` | Yes | Opaque, system-assigned medicine ID. |
| `displayName` | `String` | Yes | Human-readable name used in search results. |
| `genericName` | `String` | No | Generic/active-ingredient name when known. |
| `brandName` | `String` | No | Brand name when applicable. |
| `strength` | `String` | No | Human-readable strength; no parsing contract is implied. |
| `dosageForm` | `String` | No | Tablet, syrup, cream, or another domain label. |
| `description` | `String` | No | Optional descriptive text. |
| `requiresPrescription` | `bool` | Yes | Domain classification; it is not a substitute for legal advice. |

Relationships:

- A `Medicine` may have zero or more `MedicineAvailability` records.
- Availability is related by `medicineId`; a `Medicine` does not embed branch
  inventory or reservation state.
- A `Medicine` does not contain a `Pharmacy`, `PharmacyBranch`, or `Reservation`.

### 2. Pharmacy

Owned by `features/pharmacies`.

| Field | Type | Required? | Notes |
| --- | --- | --- | --- |
| `id` | `String` | Yes | Opaque, system-assigned pharmacy organization ID. |
| `displayName` | `String` | Yes | Public pharmacy name. |
| `description` | `String` | No | Optional public description. |
| `isActive` | `bool` | Yes | Whether the organization is currently available to the app. |

Relationships:

- A `Pharmacy` owns zero or more `PharmacyBranch` records.
- Branches reference the organization using `pharmacyId`.
- A `Pharmacy` does not own medicine availability directly; availability is
  attached to a branch.

### 3. PharmacyBranch

Owned by `features/pharmacies`.

| Field | Type | Required? | Notes |
| --- | --- | --- | --- |
| `id` | `String` | Yes | Opaque, system-assigned branch ID. |
| `pharmacyId` | `String` | Yes | ID of the owning `Pharmacy`. |
| `displayName` | `String` | Yes | Public branch name or label. |
| `location` | `Location` | Yes | Latitude/longitude value object. |
| `addressLabel` | `String` | Yes | Human-readable address for display. |
| `phoneNumber` | `String` | No | Public contact number when available. |
| `openingHours` | `OpeningHours` | No | Optional domain value object defined above. |
| `isActive` | `bool` | Yes | Whether the branch can currently be browsed/used. |

Relationships:

- Every branch belongs to exactly one `Pharmacy` through `pharmacyId`.
- A branch may have zero or more `MedicineAvailability` records.
- A `Reservation` targets one branch through `pharmacyBranchId`.
- Branch identity is distinct from organization identity; consumers must not
  use `pharmacyId` where a `pharmacyBranchId` is required.

### 4. MedicineAvailability

Owned by `features/pharmacies` because it answers availability at a physical
branch. The medicine feature may consume the read-only repository contract but
must not own or mutate inventory data.

| Field | Type | Required? | Notes |
| --- | --- | --- | --- |
| `medicineId` | `String` | Yes | Related medicine ID. |
| `pharmacyBranchId` | `String` | Yes | Branch where the status applies. |
| `status` | `MedicineAvailabilityStatus` | Yes | `available`, `unavailable`, or `unknown`. |
| `observedAt` | `DateTime` | Yes | UTC instant when the source observation was made. |
| `validUntil` | `DateTime` | No | Optional UTC freshness deadline supplied by the source. |
| `lastUpdatedAt` | `DateTime` | No | Optional UTC instant when the record was last changed. |

Relationships and privacy:

- The identity of an availability record is the pair
  `(medicineId, pharmacyBranchId)`; no public record ID is required.
- A record describes status only. Exact inventory quantities, stock levels,
  batch data, and supplier data are not part of this public contract.
- If a future product decision explicitly makes a quantity public, it must be
  added as a separately reviewed optional field with its own privacy and stale
  data rules. It must not be inferred from `status`.

#### Availability status and stale data

`MedicineAvailabilityStatus` has three domain values:

- `available`: the latest accepted observation says the medicine can be
  requested at the branch.
- `unavailable`: the latest accepted observation says it cannot be requested.
- `unknown`: no reliable conclusion can be made.

Repository reads use this wrapper when a record may be absent:

```text
MedicineAvailabilityLookup {
  medicineId: String
  pharmacyBranchId: String
  state: MedicineAvailabilityLookupState
  record: MedicineAvailability? // null only when state == missing
}

MedicineAvailabilityLookupState {
  available
  unavailable
  unknown       // a record exists with no reliable conclusion
  stale         // a record exists but is outside the freshness policy
  missing       // no availability record exists for a valid pair
}
```

`notFound` is not a lookup state: if the medicine or branch does not exist,
the repository returns the shared `notFound` failure. If both exist but no
availability record exists, it returns `state == missing` and never fabricates
an `unavailable` record. A record with `status == unknown` is different from a
missing record because the source explicitly supplied an observation that could
not establish availability.

Freshness is separate from status. A record is stale when its `validUntil` has
passed, or when the product’s configured freshness threshold has passed since
`observedAt` if `validUntil` is absent. The threshold is a product/configuration
decision, not a hard-coded backend assumption.

When stale:

1. The UI must label the information as stale or unavailable for confirmation;
   it must not present stale `available` as a guarantee.
2. A repository must preserve the distinction as `MedicineAvailabilityLookupState.stale`;
   the underlying record may retain its original `available`, `unavailable`,
   or `unknown` status for diagnostic/display purposes.
3. Reservation creation must always perform a fresh backend-authoritative
   availability check. A cached or stale availability result is never proof of
   stock.
4. Clients must not mutate a stale record into `available` or `unavailable`.

#### Missing availability records

The absence of a `MedicineAvailability` record is not equivalent to
`unavailable`. Consumers must distinguish these cases:

- **Unknown availability**: an availability record exists with status
  `unknown`; the record cannot establish whether the medicine is available.
- **Unavailable medicine**: an availability record exists with status
  `unavailable` and is fresh enough to support that conclusion.
- **Stale availability**: an availability record exists but its freshness
  deadline/threshold has passed. It must not be treated as a current
  `available` guarantee.
- **Missing availability record**: the medicine and branch both exist, but no
  availability record exists for the pair. This maps to lookup state `missing`.
- **Not-found medicine or branch**: the medicine or branch itself does not
  exist in the authoritative catalog. This maps to `notFound` and is not an
  availability status.

For a valid branch and medicine with no availability record, the repository
returns `MedicineAvailabilityLookup(state: missing, record: null)`; it must
never silently manufacture `unavailable`. A request for a nonexistent medicine
or branch returns `notFound` rather than an unknown availability.

### 5. UserSession

Owned by `features/auth`. This model exposes identity state, not credentials or
tokens.

| Field | Type | Required? | Notes |
| --- | --- | --- | --- |
| `status` | `UserSessionStatus` | Yes | `guest` or `authenticated`. |
| `userId` | `String` | No | Required when authenticated; null for a guest. |
| `displayName` | `String` | No | Optional display name. |
| `email` | `String` | No | Optional verified/contact email, if the product exposes it. |
| `authenticatedAt` | `DateTime` | No | UTC sign-in time when known. |
| `expiresAt` | `DateTime` | No | UTC session expiry when known. |

Invariants:

- `guest` means `userId == null`; guest sessions may browse public medicine,
  pharmacy, and branch data. Guest access to availability is allowed only when
  the pharmacy/product policy has explicitly configured that availability as
  public.
- `authenticated` means `userId != null`; protected actions use this ID and
  the auth boundary, never a user ID supplied by a UI route.
- Tokens, refresh tokens, password data, and provider-specific claims are not
  fields on `UserSession`.

### 6. Reservation

Owned by `features/reservations`.

| Field | Type | Required? | Notes |
| --- | --- | --- | --- |
| `id` | `String` | Yes | Opaque, backend-authoritative reservation ID. |
| `userId` | `String` | Yes | Authenticated owner; never taken from untrusted UI input. |
| `medicineId` | `String` | Yes | Medicine being requested. |
| `pharmacyBranchId` | `String` | Yes | Branch where it will be collected. |
| `requestedQuantity` | `int` | Yes | Positive number of units requested; not a public inventory count. |
| `status` | `ReservationStatus` | Yes | Lifecycle status below. |
| `createdAt` | `DateTime` | Yes | UTC creation time assigned by the authoritative system. |
| `updatedAt` | `DateTime` | Yes | UTC last authoritative status/change time. |
| `expiresAt` | `DateTime` | No | UTC expiry deadline when the reservation has a time limit. |
| `cancelledAt` | `DateTime` | No | Required when cancelled; UTC authoritative cancellation time. |
| `rejectionReason` | `String` | No | Safe pharmacy-side reason when rejected. |
| `rejectedAt` | `DateTime` | No | Required only when rejected; UTC authoritative timestamp. |
| `completedAt` | `DateTime` | No | Required when completed; UTC authoritative completion time. |
| `confirmedAt` | `DateTime` | No | Add when lifecycle auditing needs confirmation time; then required once confirmed. |

Relationships and invariants:

- `userId`, `medicineId`, and `pharmacyBranchId` refer to the corresponding
  models but do not embed them.
- A reservation is owned by one authenticated user and targets one branch and
  one medicine.
- Reservation state and timestamps returned by the authoritative repository
  are authoritative. A client must not invent a reservation ID or mark stock
  as reserved locally.

## Reservation lifecycle

### Statuses

`ReservationStatus` has these values:

- `pending`: creation has been submitted or is awaiting authoritative
  confirmation; it is not a guarantee of stock.
- `confirmed`: the authoritative system accepted the reservation after its
  own stock, branch, and authorization checks.
- `cancelled`: the reservation was cancelled under the cancellation policy.
- `expired`: the reservation passed its authoritative expiry deadline without
  completion.
- `completed`: the branch fulfilled/closed the reservation.
- `rejected`: an authorized pharmacy-side actor or authoritative pharmacy
  workflow declined the reservation before completion. This is distinct from
  a customer cancellation and is terminal.

Allowed transitions are intentionally one-way:

```text
pending   -> confirmed | cancelled | rejected | expired
confirmed -> cancelled | expired | completed
cancelled -> terminal
expired   -> terminal
completed -> terminal
rejected  -> terminal
```

No client may transition a reservation directly to `confirmed`, `completed`,
or `expired`. A repository refresh or command response must supply those
authoritative changes. A UI may show a local pending or locally elapsed hint,
but it must not persist that hint as a domain status.

Only an authorized pharmacy-side actor, or an authoritative service acting for
that pharmacy, may reject a reservation. The exact pharmacy roles and
branch-level permissions that qualify as authorized must be agreed with Team 1
before implementation. The customer may cancel a reservation, but must never
express that action as `rejected`; `cancelled` is customer-side withdrawal and
`rejected` is pharmacy-side refusal. Rejection may include an optional safe
`rejectionReason` and always records `rejectedAt` when the authoritative status
changes. Rejected reservations cannot be cancelled, confirmed, expired, or
completed afterward.

### CreateReservationRequest and idempotency

```text
CreateReservationRequest {
  medicineId: String
  pharmacyBranchId: String
  requestedQuantity: int
  idempotencyKey: String
}
```

`idempotencyKey` is a required, non-empty, opaque client-generated value that
remains stable across retries of the same user action. It is scoped to the
authenticated user and the create-reservation operation. Retrying the same
request with the same key must return the original authoritative result (or
the same authoritative failure) without creating a duplicate reservation.
Reusing a key with a different request payload must return `conflict`.

Stock validation and reservation creation must be atomic on the authoritative
backend: the system validates current stock and creates the reservation as one
authoritative operation. Clients cannot locally reserve, decrement, release,
or restore stock. Reservation IDs are generated and owned by the authoritative
system; clients must not derive them from the idempotency key or any other
request field.

### Creation rules

1. Creation is a protected action and requires an authenticated `UserSession`.
2. The request contains `medicineId`, `pharmacyBranchId`, and a positive
   `requestedQuantity`. The authenticated user identity comes from the auth
   boundary, not from a route or editable form field.
3. The authoritative system revalidates that the medicine and branch exist and
   are active, the user is authorized, the request is allowed, and current
   availability is sufficient. Cached `MedicineAvailability` is advisory only.
4. Success returns a fully authoritative `Reservation`, normally `pending` or
   `confirmed` according to the product policy. Failure leaves no client-owned
   reservation to reconcile unless the repository explicitly returns one.
5. The client must not expose exact remaining inventory unless that has been
   separately configured as public.

### Cancellation rules

- Cancellation is protected and limited to the authenticated owner, subject to
  an explicitly defined business policy.
- A client may request cancellation only for `pending` or `confirmed`; the
  authoritative system decides whether the request is still allowed based on
  expiry, pickup, and operational rules.
- Cancellation returns the authoritative updated reservation or a typed
  failure. The client must not assume stock was released until the operation is
  accepted.
- `completed`, `cancelled`, `expired`, and `rejected` reservations cannot be
  cancelled.

### Expiration rules

- `expiresAt`, when present, is UTC and authoritative.
- Expiration is determined by the authoritative system using its clock and
  policy. A device clock may drive display messaging but may not finalize the
  reservation.
- The client learns expiration through a repository response/refresh. It must
  not call a client-only “expire” mutation or claim that inventory has been
  released before authoritative confirmation.

### Conditional timestamps and rejection fields

All reservation timestamps are UTC and backend-authoritative. The `Reservation`
model includes these optional/conditional fields:

| Field | Type | Required? | Rule |
| --- | --- | --- | --- |
| `cancelledAt` | `DateTime` | No | Required when `status == cancelled`. |
| `rejectionReason` | `String` | No | Safe, optional explanation supplied by the pharmacy-side workflow. |
| `rejectedAt` | `DateTime` | No | Required when `status == rejected`. |
| `completedAt` | `DateTime` | No | Required when `status == completed`. |
| `confirmedAt` | `DateTime` | No | Add if confirmation time is needed for lifecycle auditing; then required when confirmation has occurred. |

For statuses where these conditional timestamps are required, a missing value
is an invalid domain result. If `confirmedAt` is not adopted for lifecycle
auditing, it remains absent from the implemented model. The contract does not
invent any additional timestamp-retention or business policy. A rejection
reason must not contain private operational details, credentials, or raw
infrastructure errors.

## Authentication and access

| Action | Guest | Authenticated user |
| --- | --- | --- |
| Browse medicines | Allowed | Allowed |
| Browse pharmacies/branches | Allowed | Allowed |
| Read availability | Conditional: allowed only when explicitly public under pharmacy/product policy | Allowed subject to pharmacy/product policy |
| Create reservation | Not allowed | Allowed, for current user |
| List own reservations | Not allowed | Allowed, own records only |
| Read reservation detail | Not allowed | Allowed, owner or explicitly authorized actor |
| Cancel reservation | Not allowed | Allowed, subject to policy and ownership |

The auth feature owns session refresh/sign-out and determines whether a session
is authenticated. Other features consume a small read-only session contract;
they do not inspect tokens or call auth data sources directly. A protected UI
action should fail clearly with an authentication-required result rather than
silently creating an anonymous reservation.

## Repository contracts

The following language-neutral signatures describe responsibilities. They are
intended to be implemented as domain interfaces with fake/in-memory versions
for tests; concrete data sources and backend clients remain inside `data/`.

### MedicineRepository — medicine_search

```text
search(query: MedicineQuery) -> Result<Page<Medicine>>
getById(medicineId: String) -> Result<Medicine>
```

Responsibilities:

- Validate and normalize search input at the domain boundary.
- Return medicine data and stable IDs only.
- Translate data-source failures to the shared failure type.
- Never fetch or mutate pharmacy inventory or reservations as a hidden side
  effect.

### PharmacyRepository — pharmacies

```text
listPharmacies(filter: PharmacyFilter?) -> Result<List<Pharmacy>>
getPharmacy(pharmacyId: String) -> Result<Pharmacy>
listBranches(filter: BranchFilter?) -> Result<List<PharmacyBranch>>
getBranch(pharmacyBranchId: String) -> Result<PharmacyBranch>
```

Responsibilities:

- Read pharmacy organization and branch data, including typed location values.
- Keep organization and branch identity distinct.
- Apply filtering/pagination semantics defined by the domain contract.
- Not create, cancel, or confirm reservations.

### MedicineAvailabilityRepository — pharmacies

#### Nearby medicine availability query

The pharmacies feature exposes one combined query for nearby branch results. It
must return branch information and its corresponding availability in the same
repository result; callers must not perform one separate branch lookup per
result.

```text
NearbyMedicineAvailabilityQuery {
  medicineId: String
  customerLocation: Location
  radiusMeters: double       // required; > 0 and bounded by product policy
  pageCursor: String?        // optional opaque cursor
  pageSize: int              // required; positive and bounded by product policy
}

NearbyMedicineAvailabilityResult {
  branch: PharmacyBranch
  availability: MedicineAvailabilityLookup
  distanceMeters: double     // calculated/returned distance; non-negative
}
```

The query returns `Result<Page<NearbyMedicineAvailabilityResult>>`. Results
are ordered by ascending `distanceMeters`; ties are resolved by a stable
backend-defined ordering using public branch display data, then branch ID.
Clients must preserve the returned order and treat `pageCursor` as opaque. The
result contains no exact inventory quantity, private inventory fields, or
backend-specific location objects. A missing availability observation is
represented according to the missing-record rules above and is not silently
converted to unavailable.

```text
getAvailability(medicineId: String, pharmacyBranchId: String)
  -> Result<MedicineAvailabilityLookup>
listAvailability(medicineId: String, branchIds: List<String>?)
  -> Result<List<MedicineAvailabilityLookup>>
findNearbyMedicineAvailability(query: NearbyMedicineAvailabilityQuery)
  -> Result<Page<NearbyMedicineAvailabilityResult>>
```

Responsibilities:

- Read and normalize status/freshness metadata for a medicine at one or more
  branches.
- Never expose exact quantities unless a separately approved public contract
  enables it.
- Mark or normalize stale observations consistently with the feature policy.
- Never treat its response as a reservation guarantee; reservation creation
  performs its own authoritative validation.
- Fulfill nearby searches as a combined branch-plus-availability result so
  consumers do not need an N+1 branch lookup sequence.

### UserSessionRepository — auth

```text
getCurrentSession() -> Result<UserSession>
observeSession() -> Stream<UserSession>
signOut() -> Result<void>
```

Responsibilities:

- Provide guest/authenticated session state without exposing credentials.
- Emit session changes needed by protected presentation flows.
- Translate expiry/sign-out into the `guest` state according to auth policy.
- Keep provider-specific authentication details private to the auth feature.

### AuthenticationRepository — auth

Authentication commands are separate from `UserSessionRepository`. They may
accept credential input at the auth boundary, but passwords and authentication
tokens must never appear in `UserSession`, `Reservation`, or any other domain
model or repository result.

```text
signUp(request: SignUpRequest) -> Result<UserSession>
signIn(request: SignInRequest) -> Result<UserSession>
requestPasswordReset(request: PasswordResetRequest) -> Result<void>
```

`SignUpRequest`, `SignInRequest`, and `PasswordResetRequest` are immutable
auth-owned command inputs. Their password fields, if required by the chosen
authentication policy, are write-only inputs consumed inside the auth boundary;
they are never returned, logged, cached in shared models, or passed to another
feature. A successful sign-up/sign-in returns a `UserSession` containing only
the identity/session state described above. Password-reset responses must not
reveal whether an account exists beyond the product’s approved safe behavior.

Responsibilities:

- Validate command input and map infrastructure failures to the shared failure
  vocabulary.
- Establish or clear session state through the auth feature’s own mechanisms.
- Keep password storage, token exchange, and provider-specific flows private to
  the auth data layer.
- Never make medicine, pharmacy, availability, or reservation repositories
  depend on authentication implementation details.

### ReservationRepository — reservations

```text
create(request: CreateReservationRequest) -> Result<Reservation>
getById(reservationId: String) -> Result<Reservation>
listMine(filter: ReservationFilter?) -> Result<Page<Reservation>>
cancel(reservationId: String) -> Result<Reservation>
```

Responsibilities:

- Require the current authenticated session for protected operations.
- Submit creation/cancellation commands and return authoritative results.
- Refresh or retrieve authoritative statuses; do not perform client-only
  lifecycle mutations.
- Map conflicts, stale availability, expiry, authorization failures, and
  validation failures to typed domain failures.
- It may accept stable IDs from other feature contracts, but it must not call
  another feature’s repository, Cubit, UI, or private data source to resolve
  them.
- The customer application does not expose a customer-side `reject` command;
  it reads an authoritative `rejected` status. Any pharmacy-side rejection
  command belongs to the pharmacy reservation workflow and must not be shared
  through the customer app’s Cubit or UI.

All repository interfaces must be usable with fake repositories that return
deterministic data, simulated stale observations, authorization failures, and
each reservation transition without a live service.

## Cross-feature ownership boundaries

| Concern | Owner | Consumers may use | Consumers must not use |
| --- | --- | --- | --- |
| Session and authentication state | `auth` | Read-only `UserSession` contract | Tokens, auth data sources, auth Cubit |
| Medicine catalog/search | `medicine_search` | `Medicine` and medicine repository contract | Medicine feature data models or Cubit |
| Pharmacy organizations and branches | `pharmacies` | `Pharmacy`, `PharmacyBranch`, repository contracts | Pharmacy data sources or private models |
| Branch-level availability | `pharmacies` | `MedicineAvailability` read contract | Exact quantity or inventory internals |
| Reservation lifecycle | `reservations` | `Reservation`, command/result contracts | Other feature repositories or stock mutation logic |
| Routes and shared state/error conventions | Shared maintainers | Documented route/model contracts | Feature-specific rules in `core/` |

Cross-feature communication uses stable IDs and domain contracts. Do not create
direct Cubit-to-Cubit dependencies. If an orchestration flow is needed, add a
reviewed application-level use case that depends only on domain interfaces.

## Navigation contracts

Routes are registered centrally in `core/routing/app_router.dart`. The route
table below is the contract for future feature routes; it does not claim that
those routes are implemented yet.

| Route | Required parameters | Optional parameters | Access |
| --- | --- | --- | --- |
| `/` | None | None | Public |
| `/medicines` | None | `query`, filters, pagination cursor | Public |
| `/medicines/:medicineId` | `medicineId` path ID | None | Public |
| `/pharmacies` | None | `latitude`, `longitude`, radius/filter | Public |
| `/pharmacies/:pharmacyId` | `pharmacyId` path ID | None | Public |
| `/pharmacies/:pharmacyId/branches/:pharmacyBranchId` | Both path IDs | None | Public |
| `/reservations` | None | status filter, pagination cursor | Authenticated |
| `/reservations/:reservationId` | `reservationId` path ID | None | Authenticated/authorized |
| `/reservations/new` | `medicineId`, `pharmacyBranchId` | requested quantity | Authenticated |

Navigation rules:

- Path parameters are opaque IDs and must be non-empty. A route must not accept
  a mutable domain object as its identity.
- Query parameters are for optional, serializable view state only. Latitude
  and longitude query values must use decimal degrees and be range-validated.
- Do not pass mutable domain objects through `extra`; reloadable screens must
  be reconstructible from route parameters and repository contracts.
- The reservation creation screen may receive IDs from navigation, but the
  reservation repository revalidates those IDs and the current session.
- Protected routes must enforce authentication at the presentation/navigation
  boundary and still enforce authorization in the repository/backend boundary.

## Unresolved design decisions

These are intentionally left open and must be decided before implementing the
affected feature behavior:

1. The freshness threshold when `MedicineAvailability.validUntil` is absent.
2. Whether `validUntil` is supplied by a source or derived entirely from app
   configuration.
3. Whether availability should be owned entirely by `pharmacies` or split into
   a separate inventory feature later; this document keeps the public contract
   branch-focused either way.
4. Overnight-period semantics, holiday/special-day interpretation, and
   timezone display behavior for the defined `OpeningHours` structure.
5. Whether reservation creation returns `pending` or `confirmed` on success.
6. Reservation expiry duration, pickup window, and whether confirmed
   reservations can be cancelled up to expiry or only before confirmation.
7. Whether a completed reservation represents pickup, fulfillment, or another
   operational event.
8. Whether requested quantities are restricted to one unit or support multiple
   units, and any medicine-specific limits.
9. Which user profile fields are public and whether email verification is
   required for reservation actions.
10. Whether unauthenticated guests may see availability, and for which
    medicines/branches pharmacy or product policy explicitly enables public
    visibility. Authenticated access may still be subject to pharmacy policy.
11. The exact pharmacy roles and branch-level permissions authorized to reject
    reservations; this must be agreed with Team 1.
12. Whether lifecycle auditing requires `confirmedAt` and, if so, the
    timestamp-retention policy for later reservation states.

## Proposed implementation order

1. Lock these shared value objects, enums, ID rules, UTC handling, and mock
   repository test fixtures.
2. Implement `auth` session contracts and protected-action plumbing with guest
   and authenticated fakes.
3. Implement medicine catalog/search contracts and screens using fake data.
4. Implement pharmacy and branch browsing, then location filtering.
5. Implement branch-level availability and stale-data presentation using
   deterministic fresh/stale/unknown fakes.
6. Implement reservations last, including authoritative-result handling,
   transition tests, cancellation, expiration, and cross-feature integration.

## Shared files requiring maintainer approval

The following are shared contracts and should not be changed casually by a
feature developer:

- `lib/main.dart`
- `lib/core/di/injection.dart`
- `lib/core/routing/app_router.dart`
- `lib/core/error/`
- `lib/core/theme/`
- `lib/core/utils/`
- `lib/shared/models/`
- `lib/shared/widgets/`
- `docs/ARCHITECTURE.md`
- `docs/INTEGRATION_CONTRACTS.md`
- `pubspec.yaml` and dependency lockfile changes

Changes to a feature’s own `lib/features/<feature>/` directory remain
feature-owned, provided they preserve the contracts above and do not introduce
dependencies on another feature’s private layers.
