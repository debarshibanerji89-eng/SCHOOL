# SafetyInspect — School Safety Compliance Platform
### Government-Grade · Supabase-Backed · Mobile-First

A full-stack Next.js 15 application for government school safety inspections.
All data is stored securely in Supabase (PostgreSQL) with Row Level Security.

---

## Architecture

```
Browser / Mobile        Next.js 15 App          Supabase (PostgreSQL)
─────────────────       ──────────────────       ─────────────────────
Login Page          →   /api/admin/users    →   auth.users
Home Dashboard      ↔   RLS-protected       ↔   public.profiles
Inspection Form     ↔   storage.ts          ↔   public.inspections
Admin Dashboard     ↔   auth.ts             ↔   (service role, server-only)
```

Auth flow: phone/username → mapped to `<id>@safetyinspect.gov.in` email → Supabase Auth JWT

---

## 1. Supabase Project Setup

### 1.1 Create a project
1. Go to supabase.com → New Project
2. Choose region close to users (Asia South 1 for India)
3. Note your Project URL and API keys (Settings → API)

### 1.2 Run the database schema
1. Open SQL Editor in Supabase dashboard
2. Paste contents of `supabase/schema.sql` → Run
3. Creates: profiles table, inspections table, RLS policies, triggers

### 1.3 Create the Admin account
1. Go to Authentication → Users → Invite user
   - Email: `jayantaadmin@safetyinspect.gov.in`
   - Password: set a strong password (min 8 chars)
2. Copy the user UUID from the users table
3. Run in SQL Editor:
```sql
INSERT INTO public.profiles (id, mobile, name, role)
VALUES ('<paste-uuid-here>', '9000000001', 'Jayanta (Admin)', 'admin')
ON CONFLICT (id) DO UPDATE SET role = 'admin';
```
4. Admin logs in as: `jayantaadmin` + password

---

## 2. Local Development

```bash
cp .env .env.local
# Edit .env.local with your Supabase keys

npm install
npm run dev
# App at http://localhost:4028
```

`.env.local` required values:
```
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=eyJ...
SUPABASE_SERVICE_ROLE_KEY=eyJ...   # from Settings → API → service_role
```

---

## 3. Production Deployment

### Vercel (Recommended)
```bash
npm install -g vercel && vercel --prod
```
Set env vars in Vercel Dashboard → Project → Settings → Environment Variables.

### Self-hosted (NIC / government server)
```bash
npm run build && npm run serve
```
Run behind nginx with SSL.

---

## 4. User Management

Login convention:
- Admin: username (e.g. `jayantaadmin`) + password
- Staff: 10-digit mobile (e.g. `9800000001`) + password

Add field inspectors via Admin Dashboard → Users tab → "Add User".

---

## 5. Application Pages

| Route | Who | Description |
|-------|-----|-------------|
| /login | All | Sign in |
| /home-dashboard | All | List inspections |
| /inspection-form | All | 13-section checklist |
| /review-export | All | Summary + PDF/Excel export |
| /my-entries | Staff | Own submissions |
| /settings | All | Password change |
| /admin-dashboard | Admin | All data + user management |
| /api/admin/users | Admin API | Server-side user CRUD |

---

## 6. Inspection Sections (13 total)

1. School Basic Information
2. Physical Safety
3. Fire Safety Management
4. Earthquake Management
5. Flood / Cyclone / Landslide Management
6. Electrical Safety
7. Safety from Constructional Hazards
8. Water Safety
9. Laboratory Safety
10. Safety of Children with Disabilities
11. Health
12. Sanitation and Hygiene
13. Safety of Children Against Sexual Abuse (POCSO)

---

## 7. Security Notes

- RLS enabled on all tables
- Staff: read/write own inspections only
- Admins: read all, manage users via server API
- SUPABASE_SERVICE_ROLE_KEY is never sent to browser
- Data stored in Supabase PostgreSQL, not localStorage

---

## 8. Scripts

```bash
npm run dev      # dev server (port 4028)
npm run build    # production build
npm run serve    # production server
npm run lint     # ESLint
npm run format   # Prettier
```

---

## 9. Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| NEXT_PUBLIC_SUPABASE_URL | YES | Supabase project URL |
| NEXT_PUBLIC_SUPABASE_ANON_KEY | YES | Public anon key |
| SUPABASE_SERVICE_ROLE_KEY | YES | Service role key (keep secret) |
| NEXT_PUBLIC_SITE_URL | Optional | Deployed app URL |

---

Tech Stack: Next.js 15, TypeScript 5, Tailwind CSS 3, Supabase (PostgreSQL + Auth), Recharts, jsPDF, xlsx, lucide-react

Built for government school safety compliance — Ministry of Education, India.
