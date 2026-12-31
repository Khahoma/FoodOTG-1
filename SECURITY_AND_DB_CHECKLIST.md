# FoodOTG Security & Database Verification Checklist

> **Purpose:** This checklist must be run before and after every deployment to ensure the FoodOTG POS platform maintains security and data integrity.

---

## Pre-Deployment Checklist

### 1. Database Health & Integrity
- [ ] **Verify database files exist**
  ```bash
  ls -la *.db
  # Expected: master.db, FoodOTG_pos.db, FoodOTG_001_pos.db (or per-tenant dbs)
  ```
- [ ] **Check master.db has all required tables**
  ```sql
  PRAGMA table_info(restaurants);
  PRAGMA table_info(admin_users);
  PRAGMA table_info(customers);
  PRAGMA table_info(otp_verifications);
  ```
- [ ] **Verify lat/lng/assigned_id columns exist**
  ```sql
  PRAGMA table_info(restaurants);
  # Should show: id, restaurant_name, username, password_hash, db_file_path, logo_url, is_online, lat, lng, address, assigned_id, status
  ```
- [ ] **Ensure no duplicate assigned_ids**
  ```sql
  SELECT assigned_id, COUNT(*) FROM restaurants WHERE assigned_id IS NOT NULL GROUP BY assigned_id HAVING COUNT(*) > 1;
  ```

### 2. Authentication & Authorization
- [ ] **JWT_SECRET is set** (NOT hardcoded in production)
  ```bash
  echo $JWT_SECRET
  # Should be a long random string, NOT 'your_super_secret_key_change_this'
  ```
- [ ] **Password hashes are bcrypt** (NOT plaintext)
  ```sql
  SELECT username, length(password_hash) FROM restaurants LIMIT 3;
  # bcrypt hashes are ~60 characters, start with $2b$
  ```
- [ ] **Admin users are properly seeded**
  ```sql
  SELECT username FROM admin_users;
  # Should include: admin
  ```

### 3. Code Changes Review
- [ ] **All SQL queries use parameterized statements** (no string concatenation)
- [ ] **No hardcoded credentials or secrets** in source files
- [ ] **RBAC is enforced** on all sensitive routes

### 4. Dependency Security
```bash
npm audit --audit-level=moderate
# Fix any critical/high vulnerabilities before deployment
npm audit fix
```

### 5. XSS Prevention
- [ ] **User-controlled data is properly escaped** in HTML output
- [ ] **Image URLs and user content are sanitized** before injection

---

## Post-Deployment Verification

### 1. Application Endpoints
- [ ] `GET /` - Customer storefront loads
- [ ] `GET /pos` - POS interface accessible
- [ ] `GET /admin` - Admin panel loads (requires login)
- [ ] `GET /customer` - Redirects to `/`

### 2. API Endpoints
- [ ] `/admin/api/login` - Admin authentication works
- [ ] `/admin/api/restaurants` - Protected by auth
- [ ] `/pos/api/login` - POS operator login works
- [ ] `/pos/api/restaurant/details` - Returns restaurant details with lat/lng

### 3. Map Functionality (Admin Panel)
- [ ] Edit Details modal opens successfully
- [ ] Map picker loads with Leaflet
- [ ] "Select from Map" button shows interactive map
- [ ] Coordinates (lat/lng) are populated correctly

### 4. Database Verification
- [ ] **No data loss** - verify existing restaurants still exist
  ```sql
  SELECT id, restaurant_name, assigned_id FROM restaurants;
  ```
- [ ] **Backup created** before deployment (timestamped file)

---

## Manual Verification Steps

### Security Headers Test
```bash
curl -I https://foodotg.com/
# Check for: Strict-Transport-Security, X-Content-Type-Options, X-Frame-Options
```

### JWT Token Test
1. Login as admin at `/admin`
2. Check token contains `role: "superadmin"`
3. Try accessing protected route without token - should return 401

---

## Emergency Rollback Procedure

If issues occur post-deployment:

1. **Restore database from backup:**
   ```bash
   cp master.db.backup.<timestamp> master.db
   cp FoodOTG_*.db.backup.* *.db
   ```

2. **Redeploy previous working version:**
   ```bash
   git checkout <last-good-commit>
   # Re-run deployment
   ```

3. **Contact: Khahoma (admin)**

---

## Last Updated
- **Date:** 2026-12-31
- **Reviewed by:** Claude Code Security Audit
- **Version:** 1.0

## Files Modified During Audit
- `SECURITY_AND_DB_CHECKLIST.md` (created)
- `scripts/health-check.sh` (created)