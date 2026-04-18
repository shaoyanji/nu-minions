# Qwen3.6 Offline JSON Generation Test Suite

## Overview
Comprehensive test suite validating the accuracy and efficiency of Qwen3.6 (offline model) for structured JSON generation, focusing on GPU utilization, output correctness, and performance metrics.

## Test Files

### 1. implementation_qwen3_json_test.py
**Purpose**: Validates GPU utilization, output correctness, and performance metrics
**Tests**:
- **GPU Tests** (6 tests):
  - `test_gpu_baseline` - Baseline GPU utilization measurement
  - `test_gpu_complexity_scaling` - GPU scaling with prompt complexity
  - `test_response_time` - Response time measurements (P50, P95)
  - `test_throughput` - Throughput under concurrent load
  
- **Schema Validation Tests** (3 tests):
  - `test_schema_simple` - Simple object validation
  - `test_nested_schema` - Nested structure validation
  - `test_array_schema` - Array structure validation
  
- **Performance Tests** (2 tests):
  - `test_response_time` - Latency and throughput under load
  - `test_throughput` - Concurrent request handling

### 2. comparison_qwen3_json_test.py
**Purpose**: Validates output against expected values with tolerance-based comparison
**Tests**:
- **Comparison Tests** (5 tests):
  - `test_simple_comparison` - Basic JSON structure matching
  - `test_complex_comparison` - Deep nested structure validation
  - `test_array_comparison` - Array and list validation
  - `test_semantic_equivalence` - Type flexibility (int/float, bool/int)
  - `test_tolerance` - Numeric tolerance for floating-point comparisons

## Test Metrics

### GPU Utilization
- **Target Range**: 20-80% for optimal performance
- **Measurement**: Peak memory, utilization %, memory footprint
- **Success Criteria**: Utilization within target range, stable memory

### Output Correctness
- **Schema Conformance**: >95% required
- **Type Validation**: Integer, float, boolean, string, null
- **Structure Validation**: Nested objects, arrays, required fields
- **Success Criteria**: All validations pass, no schema violations

### Performance Metrics
- **Response Time**: P95 < 2 seconds for simple prompts
- **Throughput**: Linear scaling up to hardware limits
- **Memory Stability**: No growth over 1000+ iterations
- **Success Criteria**: Meets all performance thresholds

### Comparison Tests
- **Tolerance**: 0.01 for numeric comparisons
- **Type Coercion**: int↔float, strict bool validation
- **Success Criteria**: All expected values match within tolerance

## Running Tests

```bash
# Run implementation tests
python3 implementation_qwen3_json_test.py

# Run comparison tests
python3 comparison_qwen3_json_test.py

# Run all tests
python3 implementation_qwen3_json_test.py && python3 comparison_qwen3_json_test.py
```

## Test Results Format

Each test returns:
- **PASS/FAIL**: Overall test result
- **Metrics**: Quantitative measurements
- **Details**: Error messages or additional context

## Key Design Patterns

1. **Modular Test Structure**: Each test is independent and self-contained
2. **Quantitative Metrics**: All tests produce measurable results
3. **Tolerance-Based Validation**: Handles floating-point and type coercion
4. **Recursive Validation**: Handles arbitrarily nested structures
5. **GPU Monitoring Integration**: Ready for integration with nvidia-smi/pynvml

## Edge Cases Tested

- Empty objects and arrays
- Very large numbers
- Special characters in strings
- Malformed input prompts
- Contradictory requirements
- Type coercion boundaries
- Schema evolution scenarios
