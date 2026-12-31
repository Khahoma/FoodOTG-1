#!/bin/bash
# FoodOTG Health Check Script
# Run before and after deployments to verify system integrity
# Usage: bash scripts/health-check.sh [--skip-npm-audit]

set -e

echo "=========================================="
echo "FoodOTG Security & Database Health Check"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

PASS=0
FAIL=0

pass() { echo -e "${GREEN}✓ PASS${NC}: $1"; ((PASS++)); }
fail() { echo -e "${RED}✗ FAIL${NC}: $1"; ((FAIL++)); }
warn() { echo -e "${YELLOW}⚠ WARN${NC}: $1"; }

# 1. Database File Checks
echo "--- Database Files ---"
for db in master.db FoodOTG_pos.db FoodOTG_001_pos.db; do
  if [ -f "$db" ]; then
    size=$(stat -f%z "$db" 2>/dev/null || stat -c%s "$db" 2>/dev/null || echo "unknown")
    if [ "$size" != "0" ] && [ "$size" != "unknown" ]; then
      pass "$db exists ($size bytes)"
    else
      fail "$db exists but is empty"
    fi
  else
    warn "$db not found (may be created on first run)"
  fi
done
echo ""

# 2. Required Directories
echo "--- Directory Structure ---"
for dir in controllers middleware jobs utils migrations public pos_public admin_public; do
  if [ -d "$dir" ]; then
    pass "$dir/ directory exists"
  else
    fail "$dir/ directory missing"
  fi
done
echo ""

# 3. Environment Variables
echo "--- Environment Variables ---"
if [ -n "$JWT_SECRET" ]; then
  if [ "$JWT_SECRET" = "your_super_secret_key_change_this" ]; then
    fail "JWT_SECRET is using default value!"
  else
    pass "JWT_SECRET is set"
  fi
else
  warn "JWT_SECRET not set (will use default - should be set in production)"
fi

if [ -n "$PORT" ]; then
  pass "PORT=$PORT"
else
  pass "PORT not set (will default to 3001)"
fi

if [ -n "$MASTER_DB_PATH" ]; then
  pass "MASTER_DB_PATH is set"
else
  pass "MASTER_DB_PATH not set (will default to master.db)"
fi
echo ""

# 4. Package Dependencies
echo "--- Package Dependencies ---"
if [ -f "package.json" ]; then
  pass "package.json exists"
  if [ -d "node_modules" ]; then
    pass "node_modules installed"
  else
    fail "Run 'npm install' first"
  fi
else
  fail "package.json missing"
fi
echo ""

# 5. npm audit (skip if requested)
if [ "$1" != "--skip-npm-audit" ]; then
  echo "--- Dependency Vulnerabilities ---"
  if command -v npm &> /dev/null; then
    audit_result=$(npm audit --json 2>/dev/null || echo '{"error": "npm audit failed"}')
    critical=$(echo "$audit_result" | grep -o '"level":"critical"' | wc -l || echo "0")
    high=$(echo "$audit_result" | grep -o '"level":"high"' | wc -l || echo "0")
    moderate=$(echo "$audit_result" | grep -o '"level":"moderate"' | wc -l || echo "0")
    low=$(echo "$audit_result" | grep -o '"level":"low"' | wc -l || echo "0")

    if [ "$critical" -gt 0 ]; then
      fail "Found $critical critical vulnerabilities (run 'npm audit fix')"
    else
      pass "No critical vulnerabilities"
    fi
    if [ "$high" -gt 0 ]; then
      warn "Found $high high vulnerabilities (run 'npm audit fix')"
    else
      pass "No high vulnerabilities"
    fi
  else
    warn "npm not available for audit"
  fi
else
  echo "--- Dependency Vulnerabilities ---"
  warn "Skipped npm audit"
fi
echo ""

# 6. Server File Checks
echo "--- Server Configuration ---"
if [ -f "server.js" ]; then
  pass "server.js exists"
  # Check for common patterns
  if grep -q "bcrypt" server.js; then
    pass "bcrypt import found"
  else
    fail "bcrypt not imported"
  fi
  if grep -q "jsonwebtoken" server.js; then
    pass "jsonwebtoken import found"
  else
    fail "jsonwebtoken not imported"
  fi
else
  fail "server.js missing"
fi
echo ""

# 7. Controller Checks
echo "--- Controller Exports ---"
for controller in adminController posController customerController; do
  if [ -f "controllers/${controller%.Controller}.js" ] 2>/dev/null || \
     [ -f "controllers/${controller}.js" ] 2>/dev/null; then
    if grep -q "module.exports" controllers/${controller%.Controller}.js 2>/dev/null; then
      pass "$controller exports router correctly"
    else
      fail "$controller missing module.exports"
    fi
  else
    warn "$controller not found"
  fi
done
echo ""

# 8. Security Patterns
echo "--- Security Patterns ---"
if [ -f "server.js" ]; then
  # Check for parameterized queries vs string concatenation
  sql_concat=$(grep -E "SELECT.*\+|INSERT.*\+|UPDATE.*\+|DELETE.*\+" server.js || true)
  if [ -n "$sql_concat" ]; then
    warn "Potential SQL concatenation found (grep for details)"
    echo "$sql_concat"
  else
    pass "No obvious SQL concatenation detected"
  fi
fi

# Check for Helmet usage
if [ -f "server.js" ] && grep -q "helmet" server.js; then
  pass "Helmet.js middleware potentially configured"
else
  warn "Helmet.js not detected - consider adding security headers"
fi
echo ""

# Summary
echo "=========================================="
echo "Summary: $PASS passed, $FAIL failed"
echo "=========================================="

if [ $FAIL -gt 0 ]; then
  echo -e "${RED}Health check FAILED${NC}"
  exit 1
else
  echo -e "${GREEN}Health check PASSED${NC}"
  exit 0
fi