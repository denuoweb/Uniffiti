# Software Requirements Specification

## Uniffiti — University Graffiti Reporting, Mapping, and Maintenance Management Platform (Web + Mobile)

**Document ID:** UNIFFITI-SRS-001
**Version:** 1.0 (Revised per “native mobile-only submission” requirement)
**Date:** 2026-02-07
**Product Name:** Uniffiti
**Primary Customers:** Universities (Facilities / Grounds / Maintenance / Campus Operations)
**Primary Submission Clients:** Native **Android + iOS** mobile apps
**Primary Management Client:** Web app (Flutter Web)

---

## 0. Document Control

### 0.1 Revision History

* **1.0**: Consolidated SRS for platform + web + mobile; reporting via Android/iOS only; email-link verification; device registration defined.

### 0.2 Intended Audience

* Engineering (mobile, web, backend)
* Product/Operations (tenant onboarding, subscription gating)
* QA (acceptance testing)

---

## 1. Introduction

### 1.1 Purpose

This SRS defines complete functional and nonfunctional requirements for **Uniffiti**, a multi-tenant platform enabling universities to:

1. Collect **accurate GPS + photo** graffiti reports via **native mobile apps (Android/iOS)**.
2. Automatically classify and group graffiti into **distinct “Artists”** (tags) using AI.
3. Visualize all active graffiti on a **web map**, filtered by artist.
4. Allow subscribed universities to **manage cleanup** by marking graffiti as removed.
5. Automatically **expire** graffiti records from the active platform after **one year**.

This SRS covers:

* Mobile reporting apps (Android + iOS)
* Web application (map + maintenance)
* Backend platform services (Firebase + AI processing)

### 1.2 Scope

Uniffiti provides:

* **Identity verification via school email** using a **verification link** (email-link sign-in).
* **Device registration** (the device that completes verification becomes registered for submissions).
* **GPS-accuracy-gated** reporting (≤ 3 meters) and camera capture in mobile apps.
* AI-driven graffiti detection and artist attribution (including multi-tag images).
* A web map with colored markers per artist, details on click, and artist filtering.
* Maintenance actions (subscription-gated) to remove marks from the map.
* One-year rollover expiration (automatic removal from active display).

### 1.3 Definitions and Terms

* **Tenant / University:** A university organization within Uniffiti with isolated data and configuration.
* **Reporter:** Verified user (school email) permitted to submit graffiti reports via mobile.
* **Maintenance User:** Verified user with maintenance role permitted to mark graffiti as removed in web app.
* **Artist:** A distinct graffiti tag identity (e.g., a name/tag). Artist “name” is the detected tag text.
* **Mark:** A single graffiti instance at a location (lat/lng), associated with exactly one Artist and one University.
* **Submission:** A single mobile report event containing photo + GPS + timestamp; may yield zero, one, or multiple Marks.
* **Active:** Mark appears on the map as present and requiring action.
* **Removed:** Mark has been cleaned in the real world and removed from active map view.
* **Expired:** Mark automatically removed from active platform after one year (regardless of cleanup).

### 1.4 Goals

* Minimize operational overhead (simple workflow, minimal UI/feature gimmicks).
* Provide actionable location clarity and artist grouping to prevent “unfinished tail” of remaining marks.
* Ensure high-quality submissions via native GPS gating.

### 1.5 Non-Goals (Explicitly Excluded From MVP)

* Route optimization, gamification, social features, leaderboards
* Reporter anonymity mechanisms beyond standard auth controls
* Automatic suspect identification or enforcement tooling beyond tagging
* Full work-order / ticketing system integration (beyond “mark removed”)

---

## 2. Overall Description

### 2.1 Product Perspective

Uniffiti is a SaaS platform with:

* **Mobile Apps (Flutter)** for submission (Android/iOS).
* **Web App (Flutter Web)** for map visualization and maintenance management.
* **Backend (Firebase)** for data and orchestration:

  * Firestore (structured data)
  * Cloud Storage (images)
  * Cloud Functions (AI processing, scheduled expiration, security mediation)
  * Firebase Authentication (email-link sign-in, roles)
  * Firebase Hosting (web app)
* **Maps Provider:** Google Maps (web and optionally for mobile preview if needed)
* **AI Provider:** OpenAI (image understanding/classification invoked from backend)

### 2.2 High-Level User Workflows

#### 2.2.1 Reporter (Mobile)

1. Install Uniffiti app.
2. Enter school email.
3. Receive verification email and click link on the same phone.
4. App confirms verification and registers the device.
5. Open “New Report,” wait until GPS accuracy ≤ 3m.
6. Camera button becomes enabled; capture photo.
7. Review photo (accept/retake); submit.
8. Submission is processed; if accepted, it appears on the web map under an artist.

#### 2.2.2 Maintenance (Web)

1. Open Uniffiti web app.
2. Select university (or auto-resolve after login, per configuration).
3. View map with colored markers by artist; filter by artist.
4. Click marker to see photo, timestamp, GPS.
5. If subscribed and authorized, mark as Removed.
6. Mark disappears from active map view.

### 2.3 User Classes and Roles

* **Reporter:** Can submit via mobile; cannot remove marks.
* **Maintenance:** Can remove/restore marks (subscription-gated).
* **Platform Admin:** Can onboard universities, configure email domains, set subscription status, assign roles.

### 2.4 Operating Environment

* **Mobile:** Android and iOS devices with GPS and camera.
* **Web:** Modern browsers (Chrome, Edge, Safari, Firefox).
* **Backend:** Firebase cloud services.

### 2.5 Implementation Constraints (Explicit)

* **Client stack:** Dart + Flutter for Android, iOS, and Web.
* **UI primitives:** Radix-style primitives implemented/wrapped in Flutter (project-defined).
* **Backend stack:** Firebase (Auth, Firestore, Storage, Functions, Hosting).
* **Maps:** Google Maps.
* **AI classification:** OpenAI called from Cloud Functions.

### 2.6 Assumptions and Dependencies

* University email domains can be configured per tenant (e.g., `@university.edu`).
* Mobile OS supports location and camera permissions.
* Email link verification is deliverable (SMTP/Email provider via Firebase Auth).

---

## 3. System Architecture Overview

### 3.1 Components

1. **Mobile Apps (Android/iOS)**

   * Auth (email link)
   * Device registration
   * GPS acquisition + accuracy gating
   * Camera capture and preview
   * Upload submission (photo + metadata)

2. **Web App**

   * University selection (or tenant auto-resolution)
   * Map visualization (colored markers)
   * Artist filter dropdown (All + each artist)
   * Marker detail panel
   * Maintenance actions (Remove/Restore), gated by subscription + role

3. **Backend**

   * Firestore: universities, users, roles, artists, marks, submissions, audit logs
   * Storage: images
   * Cloud Functions:

     * Submission intake / validation
     * AI classification pipeline
     * Mark creation/update logic
     * Scheduled expiration job
     * Subscription enforcement and role checks (via rules + server mediation)

### 3.2 Data Flow Summary

* Mobile uploads submission → Storage + Firestore “submission” → Function triggers AI → results create/update Artist(s) and Mark(s) → Web map updates.
* Maintenance user updates Mark status → Firestore update + audit log → map no longer shows Active marks.

---

## 4. Functional Requirements

> **Notation:** “Shall” indicates a mandatory requirement. “Should” indicates recommended for MVP but can be deferred if needed.

### 4.1 Tenant (University) Directory and Email Domain Mapping

**FR-TEN-001 (University Record)**
The system shall store a University record containing at minimum:

* university_id
* display_name
* allowed_email_domains (list)
* map_default_center (lat/lng)
* map_default_zoom
* subscription_status (active/inactive/trial or boolean)

**FR-TEN-002 (Email Domain to University Resolution)**
The system shall be able to resolve a reporter’s university from the email domain (e.g., `user@domain.edu` → matching university).

**FR-TEN-003 (Ambiguous Domain Handling)**
If multiple universities share a domain (rare but possible), the system shall require explicit university selection during sign-in.

**FR-TEN-004 (Non-Matching Email Domain)**
If the email domain does not match any configured university, the system shall refuse registration and present a message indicating the email is not eligible.

---

### 4.2 Authentication, Verification, and Device Registration (Mobile)

#### 4.2.1 Email Link Verification

**FR-AUTH-001 (Email Entry)**
The mobile app shall provide an initial screen prompting the user to enter their school email address.

**FR-AUTH-002 (Send Verification Link)**
Upon email entry, the system shall send a verification email containing a sign-in/verification link.

**FR-AUTH-003 (Link Completion Registers Device)**
When the user opens the verification link on the same phone and the app completes sign-in, the system shall register the device for that user.

**FR-AUTH-004 (Link Expiration and Single Use)**
Verification links shall expire and be single-use, consistent with the authentication provider’s configuration.

**FR-AUTH-005 (Cross-Device Link Handling)**
If the verification link is opened on a different device where the app is not installed, the user shall be instructed to open the link on the device with the installed app (or install the app, then re-request a link).

#### 4.2.2 Device Registration

**FR-DEV-001 (Installation Identifier)**
The mobile app shall generate or obtain a stable per-installation identifier (e.g., Firebase Installation ID or app-generated UUID stored securely).

**FR-DEV-002 (Registered Device Record)**
Upon successful verification, the backend shall create a Device record linking:

* user_id
* university_id
* installation_id
* platform (android/ios)
* registered_at timestamp

**FR-DEV-003 (Submission Requires Registered Device)**
The system shall only accept submissions from authenticated users whose current installation_id is registered.

**FR-DEV-004 (Reinstall Behavior)**
If the app is reinstalled (installation_id changes), the user shall be required to repeat verification to register the new installation.

---

### 4.3 Mobile Reporting App (Android/iOS)

#### 4.3.1 Permission and GPS Accuracy Gating

**FR-MOB-001 (Location Permission Prompt)**
The mobile app shall request location permission before attempting to acquire GPS accuracy.

**FR-MOB-002 (Accuracy Display)**
The mobile app shall display the current horizontal accuracy in meters when available.

**FR-MOB-003 (Accuracy Threshold)**
The camera capture action shall remain disabled until the app obtains location accuracy **≤ 3.0 meters**.

**FR-MOB-004 (Stability Requirement)**
To avoid transient spikes, the app shall require the accuracy threshold to be satisfied for at least one of:

* two consecutive location updates, or
* a continuous duration of at least 2 seconds
  (Implementation detail may vary; the end behavior shall be that “camera becomes enabled only after a stable ≤ 3m fix.”)

**FR-MOB-005 (Timeout / Failure Messaging)**
If the app cannot reach ≤ 3m accuracy within a configurable period (default: 60 seconds), the app shall display guidance (e.g., “move outdoors / enable high accuracy”) and allow the user to retry.

#### 4.3.2 Camera Capture and Review

**FR-MOB-010 (Camera Permission Prompt)**
The mobile app shall request camera permission before capture.

**FR-MOB-011 (Capture Flow)**
The mobile app shall allow the user to capture a photo.

**FR-MOB-012 (Preview and Retake)**
After capture, the app shall display a preview and provide:

* Accept
* Retake

**FR-MOB-013 (Compression/Resizing)**
The app shall compress or resize images before upload according to configured limits (target ≤ 5MB) while preserving sufficient detail for AI classification.

#### 4.3.3 Submission Upload

**FR-MOB-020 (Submission Payload)**
Upon accept, the app shall upload a Submission containing:

* university_id (resolved from verified email domain)
* user_id
* device installation_id
* captured_at timestamp (client)
* lat, lng
* horizontal_accuracy_m
* image file (to Storage) and submission metadata (to Firestore or via Function)

**FR-MOB-021 (Submission Status Feedback)**
The app shall display at least these states:

* Uploading
* Processing
* Completed (Accepted/Rejected)

**FR-MOB-022 (Offline/Retry Handling)**
If upload fails due to transient network issues, the app shall provide a retry option and shall not silently lose the submission.

---

### 4.4 Web Application (Map + Filtering + Maintenance)

#### 4.4.1 University Selection and Access Model

Uniffiti supports either:

* **Mode A:** University selection first (public/demo browsing possible), then optional login for maintenance, or
* **Mode B:** Login first, university auto-resolved by email domain

For simplicity and alignment with your original “select university → map” concept:

**FR-WEB-001 (University Selection Screen)**
The web app shall present a university selection screen.

**FR-WEB-002 (Map Initialization)**
After selecting a university, the web app shall load the map centered on the university’s default center and zoom.

**FR-WEB-003 (Unauthenticated Read Access)**
Unauthenticated users may view the map and markers for the selected university unless the university configuration indicates “private map.” (Default: public read-only map is permitted.)

> If you prefer “maintenance-only map,” set default to private and require login. The system shall support either configuration per tenant.

#### 4.4.2 Map Visualization and Artist Filtering

**FR-WEB-010 (Marker Display)**
The web app shall display a marker for each **Active** Mark in the selected university.

**FR-WEB-011 (Color by Artist)**
Markers shall be colored according to their Artist. The color assignment shall be stable per Artist within a tenant.

**FR-WEB-012 (Artist Filter Dropdown)**
The web app header shall contain a dropdown listing:

* All Artists
* Each individual Artist name present for the university

**FR-WEB-013 (Filter Behavior)**
Selecting “All Artists” shall show all Active marks. Selecting an artist shall show only marks for that artist.

**FR-WEB-014 (Marker Detail Panel)**
Clicking/tapping a marker shall open a detail panel showing:

* Photo (primary/latest)
* Coordinates (lat/lng)
* Timestamp (last_seen_at)
* Artist name

**FR-WEB-015 (Realtime or Periodic Refresh)**
The map shall reflect additions/removals within 60 seconds without requiring a hard refresh.

#### 4.4.3 Web Header Actions (Report + Maintenance)

**FR-WEB-020 (Report Button Behavior)**
Because submissions are mobile-only, the web app “Report” button shall:

* Open an instruction view containing QR code and deep links (Android/iOS) to install/open the mobile app, and/or
* Attempt to open the app via a universal/app link if installed.

**FR-WEB-021 (Maintenance Button Behavior)**
The “Maintenance” button shall navigate to the maintenance login and/or maintenance mode in the web app.

---

### 4.5 Maintenance Features (Subscription-Gated)

#### 4.5.1 Authentication and Roles

**FR-MNT-001 (Maintenance Authentication)**
The web app shall require authentication for maintenance actions.

**FR-MNT-002 (Role Enforcement)**
Only users with role `maintenance` (or `admin`) for that university shall be allowed to change Mark status.

**FR-MNT-003 (Subscription Enforcement)**
Maintenance actions shall only be enabled if the university subscription_status is Active (or Trial, if permitted by policy).

**FR-MNT-004 (Read-Only When Not Subscribed)**
If the university is not subscribed, the web app shall disable maintenance actions while still allowing map viewing (unless tenant is private).

#### 4.5.2 Mark Removal and Restore

**FR-MNT-010 (Mark as Removed)**
A maintenance user shall be able to mark an Active Mark as Removed.

**FR-MNT-011 (Removal Audit Fields)**
When a Mark is marked Removed, the system shall store:

* removed_at (server timestamp)
* removed_by_user_id

**FR-MNT-012 (Removed Hidden from Active Map)**
Removed marks shall not appear on the default “Active” map view.

**FR-MNT-013 (Undo / Restore)**
Maintenance users shall be able to restore a Removed Mark to Active.

#### 4.5.3 Audit Logging

**FR-MNT-020 (Audit Log)**
The system shall record an audit log entry for each maintenance action including:

* action_type (remove/restore)
* mark_id
* actor_user_id
* timestamp

#### 4.5.4 Minimal Data Correction (Optional, Recommended)

To keep the system operational when AI makes mistakes:

**FR-MNT-030 (Artist Rename — SHOULD)**
Maintenance users should be able to rename an Artist.

**FR-MNT-031 (Merge Artists — SHOULD)**
Maintenance users should be able to merge two Artists (with an audit record).

**FR-MNT-032 (Reassign Mark — SHOULD)**
Maintenance users should be able to reassign a Mark from one Artist to another.

(These are recommended but can be deferred if you want strict minimalism.)

---

### 4.6 AI Processing and Attribution (Backend)

#### 4.6.1 Triggering and Pipeline Control

**FR-AI-001 (Processing Trigger)**
A backend function shall be triggered when a new Submission is created and its image is uploaded.

**FR-AI-002 (Deterministic Processing State Machine)**
Each Submission shall move through explicit states:

* pending_upload (optional client-side)
* pending_processing
* processed_accepted
* processed_rejected_no_graffiti
* processed_rejected_unclassified (if needed)
* failed (transient errors after retry)

**FR-AI-003 (Retries on Provider Failures)**
If AI provider calls fail transiently, the backend shall retry with backoff up to a configured maximum.

#### 4.6.2 Graffiti Detection

**FR-AI-010 (Graffiti Presence Classification)**
The AI pipeline shall output whether graffiti is present. If not present, the submission is rejected and does not create marks.

**FR-AI-011 (Reject If No Graffiti)**
If graffiti is not detected, the system shall:

* set submission state to processed_rejected_no_graffiti
* not create/update Artist or Mark records
* handle image retention per data policy (see Section 7.5)

#### 4.6.3 Tag Instance Extraction

**FR-AI-020 (Multi-Instance Detection)**
If graffiti is detected, the AI pipeline shall identify one or more distinct graffiti instances (tag instances) in the image.

**FR-AI-021 (Tag Text Extraction)**
For each detected instance, the AI pipeline shall attempt to extract tag text (“what the graffiti says”) and provide a confidence score.

**FR-AI-022 (Multiple Artists in One Image)**
If multiple distinct tag instances belonging to different artists are detected in one image, the system shall treat them as separate results and create/update marks for each.

#### 4.6.4 Artist Matching and Creation

**FR-AI-030 (Match Existing Artist)**
For each tag instance, the pipeline shall attempt to match an existing Artist within the same university.

**FR-AI-031 (Create New Artist)**
If no match exists and the extracted tag text confidence meets threshold, the system shall create a new Artist with name equal to the extracted text (normalized).

**FR-AI-032 (Normalization Rule)**
The system shall define and apply a normalization rule for artist names, such as:

* trim whitespace
* collapse repeated spaces
* default to uppercase (recommended for consistency)

**FR-AI-033 (Unclassifiable Tag Text Handling)**
If graffiti is detected but the tag text cannot be extracted above threshold and cannot be matched to an existing Artist, the system shall:

* reject that instance (default), and
* record it in submission ai_result for operator review
  If all instances are unclassifiable, the submission shall be rejected with processed_rejected_unclassified.

(If you prefer creating a placeholder Artist like “UNREADABLE,” that can replace this rule; the system shall implement exactly one policy.)

#### 4.6.5 Mark Creation / Update Rules

**FR-MARK-001 (Mark Identity)**
A Mark shall be associated with exactly one university and one artist and shall store coordinates and timestamps.

**FR-MARK-002 (Location Proximity Matching)**
When creating/updating marks, the system shall treat a new instance as the same physical mark as an existing Active mark for that artist if within a distance threshold (default: 5 meters).

**FR-MARK-003 (Update Existing Mark)**
If a match is found, the system shall update:

* last_seen_at = submission timestamp (server time or captured_at mapped to server)
* primary_photo (per rule)
* append photo evidence reference

**FR-MARK-004 (Create New Mark)**
If no match is found, the system shall create a new Mark:

* first_seen_at = submission timestamp
* last_seen_at = submission timestamp
* status = Active

**FR-MARK-005 (Evidence Attachment for Multi-Artist)**
A single submission image shall be stored once in Storage and referenced by multiple marks as needed (no redundant physical copies required).

**FR-MARK-006 (Primary Photo Rule)**
Primary photo shown on map shall be the most recent accepted photo for that mark.

---

### 4.7 One-Year Rollover Expiration

**FR-EXP-001 (Expiration Requirement)**
All marks shall be removed from the active platform after one year regardless of cleanup state.

**FR-EXP-002 (Expiration Basis)**
Expiration shall be based on **last_seen_at** by default (i.e., marks not seen/reported for a year expire). This basis shall be consistent system-wide unless configured.

**FR-EXP-003 (Scheduled Expiration Job)**
A scheduled backend job shall run at least daily to:

* find marks where (now - last_seen_at) ≥ 365 days
* set status = Expired (or delete, per policy)

**FR-EXP-004 (Expired Not Displayed)**
Expired marks shall not appear on the default map view.

---

### 4.8 Subscription Model (Operational, Minimal)

**FR-SUB-001 (Subscription Flag)**
The system shall store subscription_status per university.

**FR-SUB-002 (Gating Enforcement)**
Maintenance actions shall be enforced by backend authorization checks and not only by UI hiding.

**FR-SUB-003 (Billing Out of Scope)**
Automated billing integration (e.g., Stripe) is out of scope for MVP; subscription_status may be set by Platform Admin.

---

## 5. External Interface Requirements

### 5.1 Mobile App UI Requirements (Android/iOS)

Screens (minimum):

1. **Welcome / Verify Email**

   * Email input
   * “Send verification link” button
2. **Verification Complete**

   * Confirms device registered and university recognized
3. **New Report**

   * GPS accuracy display (meters)
   * Disabled camera button until ≤ 3m
4. **Photo Preview**

   * Accept / Retake
5. **Submission Status**

   * Uploading / Processing / Result

### 5.2 Web App UI Requirements

Screens (minimum):

1. **University Selection**
2. **Map View**

   * Header: artist filter dropdown, Report button, Maintenance button
   * Google map with colored markers
   * Marker click detail panel
3. **Maintenance Mode**

   * Login (email link or other auth)
   * Remove/Restore controls in marker detail panel (only if authorized)

### 5.3 Software Interfaces

* **Firebase Auth:** email-link sign-in for users
* **Firestore:** CRUD on universities, artists, marks, submissions, audit logs
* **Cloud Storage:** image upload and retrieval
* **Cloud Functions:** secure processing and AI invocation
* **Google Maps:** map rendering and marker display in web
* **OpenAI API:** image classification and tag extraction

---

## 6. Data Model Requirements (MVP)

### 6.1 Collections / Entities

#### 6.1.1 Universities

* `university_id` (string)
* `display_name` (string)
* `allowed_email_domains` (string[])
* `map_center_lat`, `map_center_lng` (number)
* `map_default_zoom` (number)
* `subscription_status` (enum: inactive, trial, active)
* timestamps

#### 6.1.2 Users (Tenant-Scoped Profile)

* `user_id` (string; from Auth)
* `university_id` (string)
* `email` (string)
* `role` (enum: reporter, maintenance, admin)
* `created_at`, `last_login_at`

#### 6.1.3 Devices

* `device_id` (string)
* `user_id` (string)
* `university_id` (string)
* `installation_id` (string)
* `platform` (android/ios)
* `registered_at`
* `last_seen_at`

#### 6.1.4 Artists

* `artist_id` (string)
* `university_id` (string)
* `name` (string)
* `name_normalized` (string)
* `color_token` (string or int)
* timestamps

#### 6.1.5 Marks

* `mark_id` (string)
* `university_id` (string)
* `artist_id` (string)
* `lat`, `lng` (number)
* `first_seen_at`, `last_seen_at` (timestamp)
* `status` (enum: active, removed, expired)
* `primary_photo_ref` (string; storage path or signed URL reference strategy)
* `removed_at` (timestamp, nullable)
* `removed_by_user_id` (string, nullable)
* timestamps

#### 6.1.6 Submissions

* `submission_id` (string)
* `university_id` (string)
* `user_id` (string)
* `device_installation_id` (string)
* `captured_at_client` (timestamp)
* `received_at_server` (timestamp)
* `lat`, `lng` (number)
* `horizontal_accuracy_m` (number)
* `image_storage_path` (string)
* `processing_status` (enum)
* `ai_result` (object; see below)
* timestamps

**ai_result** should include:

* graffiti_detected (bool)
* instances: list of

  * extracted_text
  * confidence_text
  * matched_artist_id (nullable)
  * created_artist_id (nullable)
  * mark_id (nullable)
* raw_model_metadata (optional)

#### 6.1.7 Audit Logs

* `audit_id` (string)
* `university_id`
* `actor_user_id`
* `action_type` (remove/restore/rename/merge/reassign)
* `entity_type` (mark/artist)
* `entity_id`
* `timestamp`
* `details` (object)

---

## 7. Nonfunctional Requirements

### 7.1 Performance

* Web map shall support at least 500 active markers per university without UI degradation beyond reasonable map limitations.
* Mobile submission upload should complete within 15 seconds on typical LTE for compressed images.
* AI processing target: 95% of submissions processed within 60 seconds (best-effort).

### 7.2 Reliability

* AI calls shall be retried on transient failures.
* Submissions shall not be lost; failures shall remain visible as “failed” with retry mechanism (operator or automated).

### 7.3 Security

* Tenant isolation shall be enforced by Firestore Security Rules and server-side checks.
* Only registered devices of verified users shall be allowed to submit.
* Only authorized maintenance users for subscribed tenants shall be allowed to update mark statuses.
* Image access shall be controlled (e.g., signed URLs or authenticated access) consistent with tenant privacy mode.

### 7.4 Privacy and Data Minimization (Operational Requirements)

* Reporter identity shall not be displayed publicly on the map UI by default.
* The platform shall store only what is necessary to operate: submission metadata, audit logs, and images per policy.

### 7.5 Data Retention Policy (Required Behavioral Choice)

The system shall implement one of the following retention strategies (choose and enforce consistently):

* Keep accepted images for Active/Removed marks; delete images for rejected submissions within 24 hours.

The chosen policy shall be documented in configuration and enforced by scheduled deletion where applicable.

### 7.6 Maintainability and Observability

* System shall log: submission creation, AI outcomes, mark updates, maintenance actions, expiration actions.
* Errors shall be traceable by submission_id and mark_id.

---

## 8. Acceptance Criteria (System-Level)

### 8.1 Mobile Verification and Registration

1. User enters a school email; verification email is sent.
2. Clicking the verification link on the same phone signs in the user.
3. Device is registered (device record exists) and user is associated with the correct university.

### 8.2 GPS-Gated Reporting

1. New Report screen shows accuracy in meters.
2. Camera button is disabled until accuracy ≤ 3m (stable).
3. User captures photo, previews, retakes, or accepts.
4. Submission uploads with coordinates, accuracy, timestamps, and image.

### 8.3 AI Classification Outcomes

1. If no graffiti detected, submission is rejected and creates no marks.
2. If graffiti detected and matches existing artist, mark is created/updated and appears on web map under that artist.
3. If graffiti detected and new artist, artist is created using extracted tag text and appears in dropdown.
4. If multiple tag instances in one image, marks are created/updated for each and appear appropriately.

### 8.4 Web Map and Filtering

1. Selecting university shows map and markers.
2. Dropdown shows All Artists + each artist.
3. Selecting artist filters markers.
4. Clicking marker shows photo, coordinates, last_seen timestamp.

### 8.5 Maintenance Removal (Subscribed)

1. Maintenance user authenticates.
2. If university subscription active and user has maintenance role, “Mark Removed” action is available.
3. Marking removed stores removed_at and removed_by_user_id and hides the mark from active map.
4. Restore returns mark to active map.
5. Audit log entries exist for each action.

### 8.6 One-Year Expiration

1. A mark whose last_seen_at is older than 365 days is set to Expired by the scheduled job.
2. Expired marks do not appear in active map views.

---

## 9. Out of Scope / Future Enhancements

* Billing automation and invoicing (Stripe)
* Manual review queue for unclassifiable graffiti (unless later requested)
* Advanced maintenance dashboards (lists, priorities, SLA)
* Clustering/heatmap overlays beyond basic marker display
* Offline queued submissions beyond simple retry

---

## 10. Implementation Notes (Non-Requirements, Clarifying Alignment)

* Flutter supports Android/iOS + Web, enabling shared models, validation, and UI primitives.
* Firebase Auth email-link sign-in matches your “enter email → receive link → phone registered” workflow.
* AI calls should be done server-side (Cloud Functions) to protect API keys and centralize processing rules.
* Google Maps integration on Flutter Web may use a dedicated web plugin or a platform-view/JS interop approach; the system requirement is “Google Map with colored clickable markers,” not a specific plugin choice.

---
