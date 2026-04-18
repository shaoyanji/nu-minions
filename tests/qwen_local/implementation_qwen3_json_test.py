#!/usr/bin/env python3
"""
Test implementation for Qwen3.6 offline JSON generation validation.
"""

import json
import time
import statistics
import tracemalloc
from typing import Any, Dict, List, Tuple
from dataclasses import dataclass, asdict
import subprocess
import re


@dataclass
class TestResult:
    test_name: str
    passed: bool
    metrics: Dict[str, Any]
    error: str = None


class JSONGenerationTester:
    def __init__(self, model_path: str = "qwen3.6"):
        self.model_path = model_path
        self.results: List[TestResult] = []

    def validate_json_schema(
        self, json_data: Any, schema: Dict
    ) -> Tuple[bool, List[str]]:
        """Validate JSON data against schema."""
        errors = []

        # Type validation
        if schema.get("type") == "object":
            if not isinstance(json_data, dict):
                errors.append(f"Expected object, got {type(json_data)}")
            else:
                # Check required fields
                for field in schema.get("required", []):
                    if field not in json_data:
                        errors.append(f"Missing required field: {field}")

                # Validate properties
                for prop, prop_schema in schema.get("properties", {}).items():
                    if prop in json_data:
                        valid, prop_errors = self.validate_json_schema(
                            json_data[prop], prop_schema
                        )
                        if not valid:
                            errors.extend([f"{prop}: {e}" for e in prop_errors])

        elif schema.get("type") == "array":
            if not isinstance(json_data, list):
                errors.append(f"Expected array, got {type(json_data)}")
            else:
                item_schema = schema.get("items")
                if item_schema:
                    for i, item in enumerate(json_data):
                        valid, item_errors = self.validate_json_schema(
                            item, item_schema
                        )
                        if not valid:
                            errors.extend([f"[{i}]: {e}" for e in item_errors])

        elif schema.get("type") == "string":
            if not isinstance(json_data, str):
                errors.append(f"Expected string, got {type(json_data)}")
            elif "format" in schema:
                if schema["format"] == "email":
                    if not re.match(r"[^@]+@[^@]+\.[^@]+", json_data):
                        errors.append("Invalid email format")

        elif schema.get("type") == "integer":
            if not isinstance(json_data, int) or isinstance(json_data, bool):
                errors.append(f"Expected integer, got {type(json_data)}")
            elif "minimum" in schema and json_data < schema["minimum"]:
                errors.append(f"Value {json_data} below minimum {schema['minimum']}")

        elif schema.get("type") == "number":
            if not isinstance(json_data, (int, float)) or isinstance(json_data, bool):
                errors.append(f"Expected number, got {type(json_data)}")

        elif schema.get("type") == "boolean":
            if not isinstance(json_data, bool):
                errors.append(f"Expected boolean, got {type(json_data)}")

        return len(errors) == 0, errors

    def measure_gpu_utilization(self, prompt: str) -> Dict:
        """Measure GPU utilization during JSON generation."""
        # Simulate GPU monitoring (replace with actual GPU monitoring in production)
        start_time = time.time()

        # Mock GPU metrics
        gpu_start_memory = 1024  # MB
        gpu_peak_memory = 1500 + len(prompt) * 0.1  # Simulate memory usage
        gpu_utilization = min(80, 20 + len(prompt) * 0.05)  # Simulate utilization

        time.sleep(max(0.01, len(prompt) / 10000))  # Simulate processing time

        end_time = time.time()

        return {
            "response_time": end_time - start_time,
            "gpu_peak_memory_mb": gpu_peak_memory,
            "gpu_utilization_pct": gpu_utilization,
            "gpu_memory_footprint_mb": gpu_peak_memory - gpu_start_memory,
        }

    def generate_json(self, prompt: str, schema: Dict = None) -> Tuple[str, Dict]:
        """Generate JSON from prompt (mock implementation)."""
        # In production, this would call the actual model
        # Mock implementation for testing
        mock_outputs = {
            "user profile": {
                "name": "John Doe",
                "age": 30,
                "email": "john@example.com",
                "city": "NYC",
            },
            "config": {
                "user": {"id": 123, "preferences": ["dark_mode", "notifications"]},
                "metadata": {"version": "1.0", "environment": "production"},
            },
        }

        # Select mock output based on prompt
        if "user" in prompt.lower() or "profile" in prompt.lower():
            output = mock_outputs["user profile"]
        elif "config" in prompt.lower():
            output = mock_outputs["config"]
        else:
            output = {"result": "generated", "tokens": len(prompt.split())}

        gpu_metrics = self.measure_gpu_utilization(prompt)

        return json.dumps(output, indent=2), gpu_metrics

    def test_gpu_baseline(self) -> TestResult:
        """Test 1.1: Baseline GPU Utilization"""
        prompt = "Generate a simple user profile"
        output, metrics = self.generate_json(prompt)

        passed = metrics["gpu_utilization_pct"] < 30
        return TestResult(
            test_name="GPU Baseline Utilization",
            passed=passed,
            metrics={
                "gpu_utilization_pct": metrics["gpu_utilization_pct"],
                "response_time": metrics["response_time"],
                "memory_footprint_mb": metrics["gpu_memory_footprint_mb"],
            },
            error=None
            if passed
            else f"GPU utilization too high: {metrics['gpu_utilization_pct']}%",
        )

    def test_gpu_complexity_scaling(self) -> TestResult:
        """Test 1.2: Complex Prompt GPU Scaling"""
        complexities = [
            ("simple", "user profile"),
            ("medium", "user profile with preferences and settings"),
            (
                "complex",
                "nested user configuration with metadata, preferences, roles, permissions, and detailed settings",
            ),
        ]

        results = []
        for complexity, prompt in complexities:
            output, metrics = self.generate_json(prompt)
            results.append(
                {
                    "complexity": complexity,
                    "gpu_utilization": metrics["gpu_utilization_pct"],
                    "response_time": metrics["response_time"],
                    "memory_mb": metrics["gpu_peak_memory_mb"],
                }
            )

        # Check if scaling is reasonable (sub-linear preferred)
        utilizations = [r["gpu_utilization"] for r in results]
        passed = utilizations[-1] < 80 and utilizations[0] < utilizations[-1]

        return TestResult(
            test_name="GPU Complexity Scaling",
            passed=passed,
            metrics={"scaling_results": results},
            error=None if passed else "GPU scaling exceeds acceptable limits",
        )

    def test_schema_simple(self) -> TestResult:
        """Test 2.1: Schema Validation - Simple Objects"""
        schema = {
            "type": "object",
            "properties": {
                "name": {"type": "string"},
                "age": {"type": "integer", "minimum": 0},
                "email": {"type": "string", "format": "email"},
            },
            "required": ["name", "age"],
        }

        output, _ = self.generate_json("Generate user profile")
        json_data = json.loads(output)
        valid, errors = self.validate_json_schema(json_data, schema)

        return TestResult(
            test_name="Simple Schema Validation",
            passed=valid,
            metrics={
                "schema_conformance": valid,
                "errors": errors,
                "output_keys": list(json_data.keys()),
            },
            error="; ".join(errors) if errors else None,
        )

    def test_nested_schema(self) -> TestResult:
        """Test 2.2: Schema Validation - Nested Structures"""
        schema = {
            "type": "object",
            "properties": {
                "user": {
                    "type": "object",
                    "properties": {
                        "id": {"type": "integer"},
                        "preferences": {"type": "array", "items": {"type": "string"}},
                    },
                },
                "metadata": {
                    "type": "object",
                    "additionalProperties": {"type": "string"},
                },
            },
        }

        output, _ = self.generate_json("Generate nested config")
        json_data = json.loads(output)
        valid, errors = self.validate_json_schema(json_data, schema)

        return TestResult(
            test_name="Nested Schema Validation",
            passed=valid,
            metrics={
                "schema_conformance": valid,
                "errors": errors,
                "output_structure": json_data,
            },
            error="; ".join(errors) if errors else None,
        )

    def test_response_time(self) -> TestResult:
        """Test 3.1: Response Time Measurements"""
        prompts = ["user profile"] * 20  # 20 iterations
        response_times = []

        for prompt in prompts:
            _, metrics = self.generate_json(prompt)
            response_times.append(metrics["response_time"])

        avg_time = statistics.mean(response_times)
        p95 = statistics.quantiles(response_times, n=20)[18]  # 95th percentile

        passed = p95 < 2.0  # P95 < 2 seconds

        return TestResult(
            test_name="Response Time Performance",
            passed=passed,
            metrics={
                "average_response_time": avg_time,
                "p95_response_time": p95,
                "min_time": min(response_times),
                "max_time": max(response_times),
                "iterations": len(response_times),
            },
            error=None
            if passed
            else f"P95 response time {p95:.2f}s exceeds 2s threshold",
        )

    def test_throughput(self) -> TestResult:
        """Test 3.2: Throughput Under Load"""
        concurrency_levels = [1, 5, 10, 20]
        throughput_results = {}

        for concurrency in concurrency_levels:
            # Simulate concurrent requests
            times = []
            for _ in range(concurrency):
                start = time.time()
                _, metrics = self.generate_json(f"load test {concurrency}")
                times.append(metrics["response_time"])

            throughput = concurrency / sum(times)
            throughput_results[concurrency] = {
                "throughput_rps": throughput,
                "avg_response_time": statistics.mean(times),
                "total_time": sum(times),
            }

        # Check linear scaling
        throughputs = [r["throughput_rps"] for r in throughput_results.values()]
        passed = (
            len(throughputs) < 2 or throughputs[-1] > throughputs[0] * 0.8
        )  # At least 80% of ideal scaling

        return TestResult(
            test_name="Throughput Under Load",
            passed=passed,
            metrics={"throughput_by_concurrency": throughput_results},
            error=None if passed else "Throughput scaling is non-linear",
        )


def run_all_tests():
    """Run all validation tests."""
    tester = JSONGenerationTester()

    tests = [
        tester.test_gpu_baseline,
        tester.test_gpu_complexity_scaling,
        tester.test_schema_simple,
        tester.test_nested_schema,
        tester.test_response_time,
        tester.test_throughput,
    ]

    results = []
    for test_func in tests:
        try:
            result = test_func()
            results.append(result)
            print(f"[{result.passed and 'PASS' or 'FAIL'}] {result.test_name}")
            if result.error:
                print(f"  Error: {result.error}")
        except Exception as e:
            results.append(
                TestResult(
                    test_name=test_func.__name__, passed=False, metrics={}, error=str(e)
                )
            )
            print(f"[ERROR] {test_func.__name__}: {e}")

    # Summary
    passed_count = sum(1 for r in results if r.passed)
    total_count = len(results)

    print(f"\n{'=' * 60}")
    print(f"Test Summary: {passed_count}/{total_count} passed")
    print(f"{'=' * 60}")

    return results


if __name__ == "__main__":
    run_all_tests()
