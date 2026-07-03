# XRDA3 Smart Society Platform — Design Document

**Date:** 2026-03-15
**Status:** Approved
**Scope:** MVP — Layer 1 (Society Core) + Layer 3 (Smart Access & Security)

---

## Overview

A society/apartment management platform with mobile app and web admin portals. The USP is software-based smart access (QR codes, PINs, digital keys) with future IoT hardware integration readiness.

**3 applications:**
- Mobile App (Flutter) — Residents, Tenants, Security Guards
- Society Admin Panel (PHP+Bootstrap) — Society committee
- XRDA3 Super Admin Panel (PHP+Bootstrap) — Platform management

**6 user roles:** Resident/Owner, Tenant, Security Guard, Society Admin, Builder, XRDA3 Super Admin

---

## Technology Stack

| Component | Technology |
|-----------|-----------|
| Mobile App | Flutter + Dart |
| State Management | GetX |
| Backend API | PHP REST API (procedural, like portermain) |
| Database | MySQL 8.0 |
| Auth | Firebase Phone OTP (app), Email/Password (admin panels) |
| Web Portals | PHP + Bootstrap + jQuery |
| Push Notifications | Firebase Cloud Messaging |
| Payment Gateway | Deferred (billing module built, gateway added later) |
| Smart Access | Software-only (QR/PIN), hardware-ready APIs |

---

## MVP Modules (7 modules)

| # | Module | Priority | Layer |
|---|--------|----------|-------|
| 1 | Resident & Society Management | P0 | 1 |
| 2 | Maintenance & Billing | P0 | 1 |
| 3 | Smart Access (QR/PIN/Digital Keys) | P0 | 3 |
| 4 | Visitor Management | P0 | 3 |
| 5 | Society Communication (Notices/Polls) | P1 | 1 |
| 6 | Complaint & Service Requests | P1 | 1 |
| 7 | Facility Booking | P2 | 1 |

---

## Project Structure

```
smartlockfull/
├── backend/
│   ├── api/v1/
│   │   ├── router.php
│   │   ├── ApiAuth.php
│   │   ├── ApiResponse.php
│   │   └── handlers/
│   │       ├── auth/
│   │       ├── society/
│   │       ├── resident/
│   │       ├── maintenance/
│   │       ├── communication/
│   │       ├── complaint/
│   │       ├── facility/
│   │       ├── access/
│   │       ├── visitor/
│   │       └── admin/
│   ├── include/
│   │   ├── dbconfig.php
│   │   ├── security.php
│   │   └── helpers.php
│   ├── admin/                  # XRDA3 Super Admin Panel
│   ├── society_admin/          # Society Admin Panel
│   └── uploads/
│
├── app/                        # Flutter Mobile App
│   ├── lib/
│   │   ├── api/
│   │   ├── controllers/
│   │   ├── models/
│   │   ├── screens/
│   │   ├── widgets/
│   │   ├── services/
│   │   ├── utils/
│   │   └── main.dart
│   ├── android/
│   ├── ios/
│   └── pubspec.yaml
│
└── db/
    └── schema.sql
```

---

## Database Schema

### Foundation
```sql
tbl_society          (id, name, address, city, state, pincode, logo, subscription_plan, status, created_at)
tbl_tower            (id, society_id, name, total_floors, total_flats)
tbl_flat             (id, tower_id, flat_number, floor, type, area_sqft, status)
```

### Users
```sql
tbl_user             (id, phone, name, email, avatar, firebase_uid, role, status, created_at)
tbl_resident         (id, user_id, society_id, flat_id, resident_type[owner/tenant], is_primary, move_in_date, move_out_date, status)
tbl_family_member    (id, resident_id, name, relation, phone, age)
tbl_vehicle          (id, resident_id, vehicle_type, vehicle_number, model, color)
```

### Maintenance & Billing
```sql
tbl_maintenance_head (id, society_id, name, amount, frequency, is_active)
tbl_maintenance_bill (id, society_id, flat_id, month, year, total_amount, due_date, penalty_amount, status[pending/paid/overdue], generated_at)
tbl_bill_item        (id, bill_id, head_id, amount, description)
tbl_payment          (id, bill_id, resident_id, amount, payment_mode, transaction_id, payment_date, receipt_number)
```

### Communication
```sql
tbl_notice           (id, society_id, tower_id[nullable], title, content, type[general/emergency], posted_by, created_at, expires_at)
tbl_poll             (id, society_id, question, options_json, end_date, created_by)
tbl_poll_vote        (id, poll_id, user_id, option_index, voted_at)
```

### Complaints
```sql
tbl_complaint        (id, society_id, flat_id, raised_by, category, title, description, images_json, assigned_to, priority, status[open/in_progress/resolved/closed], resolution_note, sla_hours, created_at, resolved_at)
tbl_complaint_category (id, society_id, name, default_sla_hours)
```

### Facility Booking
```sql
tbl_facility         (id, society_id, name, description, capacity, booking_rules_json, is_active)
tbl_facility_booking (id, facility_id, resident_id, date, start_time, end_time, status[pending/approved/rejected/cancelled], approved_by)
```

### Smart Access (USP)
```sql
tbl_access_point     (id, society_id, name, type[main_gate/tower_gate/door], location, device_id[nullable], status)
tbl_digital_key      (id, access_point_id, issued_to, issued_by, key_type[permanent/temporary/one_time], qr_code, pin_code, valid_from, valid_until, is_active, used_count)
tbl_access_log       (id, access_point_id, user_id, key_id[nullable], access_type[qr/pin/app], direction[entry/exit], timestamp)
```

### Visitor Management
```sql
tbl_visitor          (id, society_id, flat_id, name, phone, purpose, vehicle_number, visitor_type[guest/delivery/staff], pre_registered, qr_code, pin_code, valid_from, valid_until, status[expected/checked_in/checked_out/rejected], approved_by, checked_in_at, checked_out_at, created_by)
tbl_visitor_blacklist(id, society_id, phone, name, reason, blacklisted_by, created_at)
tbl_staff_entry      (id, society_id, staff_name, staff_type[maid/driver/cook/vendor], phone, flat_id, check_in, check_out, approved_by)
```

### Admin
```sql
tbl_admin            (id, name, email, password_hash, role[super_admin/society_admin], society_id[nullable], permissions_json, status)
tbl_subscription     (id, society_id, plan_name, max_flats, features_json, start_date, end_date, status)
tbl_audit_log        (id, society_id, user_id, action, details, ip_address, created_at)
```

---

## API Endpoints

### Auth
```
POST   /api/v1/auth/send-otp
POST   /api/v1/auth/verify-otp
POST   /api/v1/auth/refresh-token
GET    /api/v1/auth/profile
PUT    /api/v1/auth/profile
```

### Society & Resident
```
GET    /api/v1/society/{id}
GET    /api/v1/society/{id}/directory
POST   /api/v1/society/join
GET    /api/v1/resident/family
POST   /api/v1/resident/family
GET    /api/v1/resident/vehicles
POST   /api/v1/resident/vehicles
```

### Maintenance & Billing
```
GET    /api/v1/maintenance/bills
GET    /api/v1/maintenance/bills/{id}
POST   /api/v1/maintenance/bills
POST   /api/v1/maintenance/pay/{id}
GET    /api/v1/maintenance/receipts
```

### Communication
```
GET    /api/v1/notices
POST   /api/v1/notices
GET    /api/v1/polls
POST   /api/v1/polls/{id}/vote
```

### Complaints
```
POST   /api/v1/complaints
GET    /api/v1/complaints
PUT    /api/v1/complaints/{id}/assign
PUT    /api/v1/complaints/{id}/resolve
```

### Facility Booking
```
GET    /api/v1/facilities
GET    /api/v1/facilities/{id}/slots
POST   /api/v1/facilities/book
GET    /api/v1/facilities/bookings
PUT    /api/v1/facilities/bookings/{id}
```

### Smart Access (USP)
```
GET    /api/v1/access/my-keys
POST   /api/v1/access/generate-key
POST   /api/v1/access/unlock
POST   /api/v1/access/verify
GET    /api/v1/access/logs
```

### Visitor Management
```
POST   /api/v1/visitors/pre-register
GET    /api/v1/visitors
PUT    /api/v1/visitors/{id}/approve
PUT    /api/v1/visitors/{id}/checkin
PUT    /api/v1/visitors/{id}/checkout
POST   /api/v1/visitors/blacklist
GET    /api/v1/visitors/logs
```

---

## Mobile App Screens

### Common Flow
```
SplashScreen → LoginScreen (OTP) → SocietySelectScreen → HomeScreen (role-based)
```

### Resident Home
Quick Actions: Unlock Door, Approve Visitors, Pay Bills, Raise Complaint
Feed: Recent Notices, Pending Approvals, Activity Timeline

### Guard Home
Dashboard: Expected Visitors, Scan QR, Staff Entry Log, Access Logs

### Screen Modules
```
Society/       SocietyInfoScreen, DirectoryScreen, FlatDetailScreen
Maintenance/   BillListScreen, BillDetailScreen, PaymentHistoryScreen
Notices/       NoticeListScreen, NoticeDetailScreen, PollScreen
Complaints/    ComplaintListScreen, RaiseComplaintScreen, ComplaintDetailScreen
Facilities/    FacilityListScreen, BookingScreen, MyBookingsScreen
Access/        MyKeysScreen, GenerateKeyScreen, AccessLogsScreen
Visitors/      VisitorListScreen, PreRegisterScreen, VisitorApprovalScreen
Profile/       ProfileScreen, FamilyScreen, VehiclesScreen, SettingsScreen
```

---

## Key Flutter Dependencies

| Package | Purpose |
|---------|---------|
| get | State management (GetX) |
| get_storage | Encrypted local storage |
| firebase_core + firebase_auth | Phone OTP authentication |
| firebase_messaging | Push notifications |
| http | API calls |
| qr_flutter | QR code generation |
| qr_code_scanner | QR code scanning (guard) |
| image_picker | Complaint image attachments |
| shared_preferences | Settings storage |
| cached_network_image | Image caching |
| shimmer | Loading placeholders |

---

## Security

- AES-256-CBC encryption for sensitive API data (same as portermain)
- Prepared statements (mysqli) for SQL injection prevention
- Bearer token auth for mobile app
- Session-based auth for admin panels
- Rate limiting per API key
- CORS headers
- .htaccess protecting include/ and uploads/ directories

---

## Future Expansion (Post-MVP)

- Layer 2: Staff Management, Committee Tools, Asset Management, Reports
- Layer 4: Community Commerce, Marketplace
- Layer 5: CCTV AI, Parking, Move-in/out, Emergency Alerts
- Payment gateway integration (Razorpay)
- IoT hardware integration (smart locks, intercoms, gate controllers)
- WhatsApp-style community chat
