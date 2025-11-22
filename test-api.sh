#!/bin/bash

###########################################
# Weather Service API Test Suite
# Comprehensive testing for Cache-aside pattern
###########################################

# Configuration
API_URL="http://localhost:8080"
TIMEOUT=10

# Color codes for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly MAGENTA='\033[0;35m'
readonly CYAN='\033[0;36m'
readonly WHITE='\033[1;37m'
readonly NC='\033[0m' # No Color

# Test statistics
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

###########################################
# Helper Functions
###########################################

print_header() {
    echo -e "\n${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${WHITE}  Weather Service API - Comprehensive Test Suite            ${CYAN}║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}\n"
}

print_section() {
    echo -e "\n${BLUE}▶ $1${NC}"
    echo -e "${BLUE}$(printf '─%.0s' {1..60})${NC}"
}

print_test() {
    echo -e "${YELLOW}TEST $1:${NC} $2"
}

print_pass() {
    echo -e "${GREEN}✓ PASS${NC}: $1"
    ((PASSED_TESTS++))
}

print_fail() {
    echo -e "${RED}✗ FAIL${NC}: $1"
    ((FAILED_TESTS++))
}

print_info() {
    echo -e "${CYAN}ℹ${NC} $1"
}

print_result() {
    local key="$1"
    local value="$2"
    printf "${MAGENTA}%-20s${NC}: %s\n" "$key" "$value"
}

format_json() {
    if command -v jq &> /dev/null; then
        echo "$1" | jq -C '.' 2>/dev/null || echo "$1"
    elif command -v python3 &> /dev/null; then
        echo "$1" | python3 -m json.tool 2>/dev/null || echo "$1"
    else
        echo "$1"
    fi
}

# Make HTTP request and return response with status code
http_get() {
    local url="$1"
    local response=$(curl -s -w "\n%{http_code}" --max-time $TIMEOUT "$url" 2>/dev/null)
    echo "$response"
}

http_delete() {
    local url="$1"
    local response=$(curl -s -w "\n%{http_code}" -X DELETE --max-time $TIMEOUT "$url" 2>/dev/null)
    echo "$response"
}

# Extract HTTP status code (last line)
get_status_code() {
    echo "$1" | tail -n1
}

# Extract response body (all but last line)
get_body() {
    echo "$1" | sed '$d'
}

# Extract JSON field value
get_json_field() {
    local json="$1"
    local field="$2"
    if command -v jq &> /dev/null; then
        echo "$json" | jq -r ".$field" 2>/dev/null
    else
        # Handle both string values ("field":"value") and numeric values ("field":123)
        local value=$(echo "$json" | grep -o "\"$field\":[^,}]*" | sed 's/.*://;s/^"//;s/"$//')
        echo "$value"
    fi
}

# Measure execution time in milliseconds
measure_time() {
    local start=$(date +%s%N)
    eval "$1" > /dev/null 2>&1
    local end=$(date +%s%N)
    echo $(( (end - start) / 1000000 ))
}

# Validate required fields in weather response
validate_weather_response() {
    local body="$1"
    local city=$(get_json_field "$body" "city")
    local temp=$(get_json_field "$body" "temperature_c")
    local humidity=$(get_json_field "$body" "humidity_pct")
    local source=$(get_json_field "$body" "source")

    if [[ -n "$city" && -n "$temp" && -n "$humidity" && -n "$source" ]]; then
        return 0
    else
        return 1
    fi
}

###########################################
# Test Cases
###########################################

test_health_check() {
    print_section "1. Service Health Check"
    ((TOTAL_TESTS++))

    print_test "$TOTAL_TESTS" "Checking service availability"

    local response=$(http_get "${API_URL}/weather/health")
    local status=$(get_status_code "$response")
    local body=$(get_body "$response")

    print_result "HTTP Status" "$status"
    print_result "Response" "$(format_json "$body")"

    if [[ "$status" == "200" ]]; then
        print_pass "Service is UP and responding"
    else
        print_fail "Service is not available (HTTP $status)"
    fi
}

test_clear_cache() {
    print_section "2. Cache Management"
    ((TOTAL_TESTS++))

    print_test "$TOTAL_TESTS" "Clear all cache before testing"

    local response=$(http_delete "${API_URL}/weather/cache/all")
    local status=$(get_status_code "$response")
    local body=$(get_body "$response")

    print_result "HTTP Status" "$status"
    print_result "Response" "$(format_json "$body")"

    if [[ "$status" == "200" ]]; then
        print_pass "Cache cleared successfully"
    else
        print_fail "Failed to clear cache (HTTP $status)"
    fi
}

test_cache_miss() {
    print_section "3. Cache MISS Scenario (First Request)"
    ((TOTAL_TESTS++))

    local city="London"
    print_test "$TOTAL_TESTS" "Request for $city (should be from database)"

    local start_time=$(date +%s%N)
    local response=$(http_get "${API_URL}/weather?city=${city}")
    local end_time=$(date +%s%N)
    local elapsed=$(( (end_time - start_time) / 1000000 ))

    local status=$(get_status_code "$response")
    local body=$(get_body "$response")
    local source=$(get_json_field "$body" "source")

    print_result "HTTP Status" "$status"
    print_result "Execution Time" "${elapsed}ms"
    print_result "Data Source" "$source"
    print_result "Response" "$(format_json "$body")"

    if [[ "$status" == "200" && "$source" == "database" ]] && validate_weather_response "$body"; then
        print_pass "Cache MISS handled correctly, data from PostgreSQL"
    else
        print_fail "Expected cache MISS with database source, got: $source"
    fi

    # Store time for comparison
    DB_TIME=$elapsed
}

test_cache_hit() {
    print_section "4. Cache HIT Scenario (Subsequent Request)"
    ((TOTAL_TESTS++))

    local city="London"
    print_test "$TOTAL_TESTS" "Second request for $city (should be from cache)"

    local start_time=$(date +%s%N)
    local response=$(http_get "${API_URL}/weather?city=${city}")
    local end_time=$(date +%s%N)
    local elapsed=$(( (end_time - start_time) / 1000000 ))

    local status=$(get_status_code "$response")
    local body=$(get_body "$response")
    local source=$(get_json_field "$body" "source")

    print_result "HTTP Status" "$status"
    print_result "Execution Time" "${elapsed}ms"
    print_result "Data Source" "$source"
    print_result "Response" "$(format_json "$body")"

    if [[ "$status" == "200" && "$source" == "cache" ]] && validate_weather_response "$body"; then
        print_pass "Cache HIT handled correctly, data from Redis"

        # Compare performance
        if [[ $elapsed -lt $DB_TIME ]]; then
            local improvement=$(( (DB_TIME - elapsed) * 100 / DB_TIME ))
            print_info "Performance improvement: ${improvement}% faster than database query"
        fi
    else
        print_fail "Expected cache HIT with cache source, got: $source"
    fi

    CACHE_TIME=$elapsed
}

test_multiple_cities() {
    print_section "5. Multiple Cities Test"

    local cities=("Paris" "Berlin" "Madrid" "Rome")

    for city in "${cities[@]}"; do
        ((TOTAL_TESTS++))
        print_test "$TOTAL_TESTS" "Request for $city (first time - should be from DB)"

        local response=$(http_get "${API_URL}/weather?city=${city}")
        local status=$(get_status_code "$response")
        local body=$(get_body "$response")
        local source=$(get_json_field "$body" "source")

        print_result "City" "$city"
        print_result "HTTP Status" "$status"
        print_result "Source" "$source"

        if [[ "$status" == "200" && "$source" == "database" ]] && validate_weather_response "$body"; then
            print_pass "$city data retrieved from database"
        else
            print_fail "$city request failed or wrong source: $source"
        fi
    done
}

test_cache_persistence() {
    print_section "6. Cache Persistence Test"

    local cities=("Paris" "Berlin" "Madrid" "Rome")

    for city in "${cities[@]}"; do
        ((TOTAL_TESTS++))
        print_test "$TOTAL_TESTS" "Request for $city (second time - should be from cache)"

        local response=$(http_get "${API_URL}/weather?city=${city}")
        local status=$(get_status_code "$response")
        local body=$(get_body "$response")
        local source=$(get_json_field "$body" "source")

        print_result "City" "$city"
        print_result "Source" "$source"

        if [[ "$status" == "200" && "$source" == "cache" ]]; then
            print_pass "$city data retrieved from cache"
        else
            print_fail "$city should be cached, got source: $source"
        fi
    done
}

test_cache_invalidation() {
    print_section "7. Cache Invalidation Test"
    ((TOTAL_TESTS++))

    local city="Paris"
    print_test "$TOTAL_TESTS" "Invalidate cache for $city"

    local response=$(http_delete "${API_URL}/weather/cache?city=${city}")
    local status=$(get_status_code "$response")

    print_result "HTTP Status" "$status"

    if [[ "$status" == "200" ]]; then
        print_pass "Cache invalidated for $city"

        # Verify cache was actually cleared
        ((TOTAL_TESTS++))
        print_test "$TOTAL_TESTS" "Verify cache invalidation - request should hit database"

        local verify_response=$(http_get "${API_URL}/weather?city=${city}")
        local verify_status=$(get_status_code "$verify_response")
        local verify_body=$(get_body "$verify_response")
        local verify_source=$(get_json_field "$verify_body" "source")

        print_result "Source after invalidation" "$verify_source"

        if [[ "$verify_status" == "200" && "$verify_source" == "database" ]]; then
            print_pass "After invalidation, data correctly fetched from database"
        else
            print_fail "Expected database source after invalidation, got: $verify_source"
        fi
    else
        print_fail "Failed to invalidate cache (HTTP $status)"
    fi
}

test_nonexistent_city() {
    print_section "8. Error Handling - Non-existent City"
    ((TOTAL_TESTS++))

    local city="NonExistentCity123"
    print_test "$TOTAL_TESTS" "Request for non-existent city: $city"

    local response=$(http_get "${API_URL}/weather?city=${city}")
    local status=$(get_status_code "$response")
    local body=$(get_body "$response")

    print_result "HTTP Status" "$status"
    print_result "Response" "$(format_json "$body")"

    if [[ "$status" == "404" ]]; then
        print_pass "Correctly returned 404 for non-existent city"
    else
        print_fail "Expected 404, got HTTP $status"
    fi
}

test_missing_parameter() {
    print_section "9. Error Handling - Missing Parameter"
    ((TOTAL_TESTS++))

    print_test "$TOTAL_TESTS" "Request without city parameter"

    local response=$(http_get "${API_URL}/weather")
    local status=$(get_status_code "$response")
    local body=$(get_body "$response")

    print_result "HTTP Status" "$status"
    print_result "Response" "$(format_json "$body")"

    if [[ "$status" == "400" ]]; then
        print_pass "Correctly returned 400 for missing parameter"
    else
        print_fail "Expected 400, got HTTP $status"
    fi
}

test_empty_parameter() {
    print_section "10. Error Handling - Empty Parameter"
    ((TOTAL_TESTS++))

    print_test "$TOTAL_TESTS" "Request with empty city parameter"

    local response=$(http_get "${API_URL}/weather?city=")
    local status=$(get_status_code "$response")
    local body=$(get_body "$response")

    print_result "HTTP Status" "$status"
    print_result "Response" "$(format_json "$body")"

    if [[ "$status" == "400" ]]; then
        print_pass "Correctly returned 400 for empty parameter"
    else
        print_fail "Expected 400, got HTTP $status"
    fi
}

test_case_sensitivity() {
    print_section "11. Case Sensitivity Test"

    local test_cases=("london" "LONDON" "LoNdOn")

    for city in "${test_cases[@]}"; do
        ((TOTAL_TESTS++))
        print_test "$TOTAL_TESTS" "Request for city with different case: $city"

        local response=$(http_get "${API_URL}/weather?city=${city}")
        local status=$(get_status_code "$response")
        local body=$(get_body "$response")

        print_result "City variant" "$city"
        print_result "HTTP Status" "$status"

        if [[ "$status" == "200" || "$status" == "404" ]]; then
            print_pass "Request handled (HTTP $status)"
            print_info "Note: Case sensitivity depends on database collation"
        else
            print_fail "Unexpected status: HTTP $status"
        fi
    done
}

test_performance_comparison() {
    print_section "12. Performance Analysis"

    print_info "Measuring performance difference between cache and database..."

    # Clear cache for London
    http_delete "${API_URL}/weather/cache?city=London" > /dev/null 2>&1
    sleep 1

    # Measure database query time (average of 3 requests)
    local db_times=()
    for i in {1..3}; do
        http_delete "${API_URL}/weather/cache?city=London" > /dev/null 2>&1
        local start=$(date +%s%N)
        http_get "${API_URL}/weather?city=London" > /dev/null 2>&1
        local end=$(date +%s%N)
        db_times+=($((  (end - start) / 1000000 )))
    done

    # Measure cache query time (average of 3 requests)
    local cache_times=()
    for i in {1..3}; do
        local start=$(date +%s%N)
        http_get "${API_URL}/weather?city=London" > /dev/null 2>&1
        local end=$(date +%s%N)
        cache_times+=($((  (end - start) / 1000000 )))
    done

    # Calculate averages
    local db_avg=$(( (${db_times[0]} + ${db_times[1]} + ${db_times[2]}) / 3 ))
    local cache_avg=$(( (${cache_times[0]} + ${cache_times[1]} + ${cache_times[2]}) / 3 ))

    print_result "Database avg time" "${db_avg}ms"
    print_result "Cache avg time" "${cache_avg}ms"

    if [[ $cache_avg -lt $db_avg ]]; then
        local speedup=$(( (db_avg - cache_avg) * 100 / db_avg ))
        print_result "Performance gain" "${speedup}%"
        print_pass "Cache is faster than database queries"
    else
        print_info "Cache performance similar to database (possibly network latency)"
    fi
}

print_summary() {
    print_section "Test Summary"

    echo ""
    print_result "Total Tests" "$TOTAL_TESTS"
    print_result "Passed" "${GREEN}${PASSED_TESTS}${NC}"
    print_result "Failed" "${RED}${FAILED_TESTS}${NC}"

    local pass_rate=$(( PASSED_TESTS * 100 / TOTAL_TESTS ))
    print_result "Pass Rate" "${pass_rate}%"

    echo ""

    if [[ $FAILED_TESTS -eq 0 ]]; then
        echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
        echo -e "${GREEN}║  ✓ ALL TESTS PASSED SUCCESSFULLY!      ║${NC}"
        echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
    else
        echo -e "${RED}╔══════════════════════════════════════════╗${NC}"
        echo -e "${RED}║  ✗ SOME TESTS FAILED                    ║${NC}"
        echo -e "${RED}╚══════════════════════════════════════════╝${NC}"
    fi

    echo ""
}

###########################################
# Main Execution
###########################################

main() {
    print_header

    # Check if jq is available
    if ! command -v jq &> /dev/null; then
        print_info "Note: 'jq' not found. JSON output will be less formatted."
        print_info "Install jq for better output: apt-get install jq / brew install jq"
        echo ""
    fi

    # Run all tests
    test_health_check
    test_clear_cache
    test_cache_miss
    test_cache_hit
    test_multiple_cities
    test_cache_persistence
    test_cache_invalidation
    test_nonexistent_city
    test_missing_parameter
    test_empty_parameter
    test_case_sensitivity
    test_performance_comparison

    # Print summary
    print_summary
}

# Run main function
main

# Exit with appropriate code
if [[ $FAILED_TESTS -eq 0 ]]; then
    exit 0
else
    exit 1
fi