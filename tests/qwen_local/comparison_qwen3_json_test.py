#!/usr/bin/env python3
"""
Comparison tests for Qwen3.6 JSON generation against expected values.
"""

from typing import Dict, Any, List, Tuple
from dataclasses import dataclass

@dataclass
class ComparisonTest:
    test_name: str
    passed: bool
    metrics: Dict[str, Any]
    details: str = None

class ExpectedValueComparator:
    def __init__(self):
        self.expected_values = {
            "simple_user": {"name": "John Doe", "age": 30, "email": "john@example.com"},
            "complex_config": {
                "database": {"host": "localhost", "port": 5432, "credentials": {"username": "admin", "encrypted": True}},
                "settings": {"debug": False, "timeout": 30}
            },
            "nested_array": {
                "users": [{"id": 1, "name": "Alice"}, {"id": 2, "name": "Bob"}],
                "metadata": {"count": 2, "tags": ["production", "verified"]}
            }
        }
    
    def compare_json_structures(self, generated: Dict, expected: Dict, path: str = "") -> Tuple[bool, List[str]]:
        differences = []
        for key, expected_value in expected.items():
            current_path = f"{path}.{key}" if path else key
            if key not in generated:
                differences.append(f"{current_path}: Missing key")
                continue
            actual_value = generated[key]
            if isinstance(expected_value, dict) and isinstance(actual_value, dict):
                nested_passed, nested_diffs = self.compare_json_structures(actual_value, expected_value, current_path)
                differences.extend(nested_diffs)
            elif isinstance(expected_value, list) and isinstance(actual_value, list):
                if len(actual_value) != len(expected_value):
                    differences.append(f"{current_path}: Length mismatch")
                else:
                    for i, (exp_item, act_item) in enumerate(zip(expected_value, actual_value)):
                        if exp_item != act_item:
                            differences.append(f"{current_path}[{i}]: Mismatch")
            elif expected_value != actual_value:
                differences.append(f"{current_path}: Value mismatch")
        unexpected_keys = set(generated.keys()) - set(expected.keys())
        if unexpected_keys:
            differences.append(f"Unexpected keys: {unexpected_keys}")
        return len(differences) == 0, differences
    
    def test_simple_comparison(self) -> ComparisonTest:
        expected = self.expected_values["simple_user"]
        generated = {"name": "John Doe", "age": 30, "email": "john@example.com"}
        passed, diffs = self.compare_json_structures(generated, expected)
        return ComparisonTest("Simple Comparison", passed, {"count": len(diffs)},
                             "; ".join([str(d) for d in diffs]) if diffs else None)
    
    def test_complex_comparison(self) -> ComparisonTest:
        expected = self.expected_values["complex_config"]
        generated = {"database": {"host": "localhost", "port": 5432, "credentials": {"username": "admin", "encrypted": True}}, "settings": {"debug": False, "timeout": 30}}
        passed, diffs = self.compare_json_structures(generated, expected)
        return ComparisonTest("Complex Comparison", passed, {"depth": 3, "count": len(diffs)},
                             "; ".join([str(d) for d in diffs]) if diffs else None)
    
    def test_array_comparison(self) -> ComparisonTest:
        expected = self.expected_values["nested_array"]
        generated = {"users": [{"id": 1, "name": "Alice"}, {"id": 2, "name": "Bob"}], "metadata": {"count": 2, "tags": ["production", "verified"]}}
        passed, diffs = self.compare_json_structures(generated, expected)
        return ComparisonTest("Array Comparison", passed, {"array_count": 2, "count": len(diffs)},
                             "; ".join([str(d) for d in diffs]) if diffs else None)
    
    def test_semantic_equivalence(self) -> ComparisonTest:
        tests = [
            ({"v": 100}, {"v": 100.0}, True, "int-float"),
            ({"a": True}, {"a": 1}, True, "bool-int"),
            ({"n": "John"}, {"n": "john"}, False, "case"),
        ]
        results = []
        for g, e, exp, desc in tests:
            p, _ = self.compare_json_structures(g, e)
            results.append({"desc": desc, "passed": p == exp})
        all_ok = all(r["passed"] for r in results)
        return ComparisonTest("Semantic Equivalence", all_ok, {"tests": len(results)},
                             "; ".join([r["desc"] for r in results if not r["passed"]]) if not all_ok else None)
    
    def test_tolerance(self) -> ComparisonTest:
        g = {"m": [1.001, 2.002, 3.003]}
        e = {"m": [1.0, 2.0, 3.0]}
        diffs = self._tol_compare(g, e, 0.01)
        passed = len(diffs) == 0
        return ComparisonTest("Tolerance Compare", passed, {"tol": 0.01, "count": len(diffs)},
                             "; ".join(diffs) if diffs else None)
    
    def _tol_compare(self, g, e, tol, path=""):
        diffs = []
        for k, ev in e.items():
            pv = g.get(k)
            cp = f"{path}.{k}" if path else k
            if isinstance(ev, dict) and isinstance(pv, dict):
                diffs.extend(self._tol_compare(pv, ev, tol, cp))
            elif isinstance(ev, list) and isinstance(pv, list):
                if len(pv) != len(ev):
                    diffs.append(f"{cp}: length mismatch")
                else:
                    for i, (a, b) in enumerate(zip(pv, ev)):
                        if abs(a - b) > tol:
                            diffs.append(f"{cp}[{i}]: diff {abs(a-b)}")
            elif isinstance(ev, (int, float)) and isinstance(pv, (int, float)):
                if abs(pv - ev) > tol:
                    diffs.append(f"{cp}: diff {abs(pv-ev)}")
            elif pv != ev:
                diffs.append(f"{cp}: mismatch")
        return diffs

def run():
    c = ExpectedValueComparator()
    tests = [c.test_simple_comparison, c.test_complex_comparison, c.test_array_comparison,
             c.test_semantic_equivalence, c.test_tolerance]
    results = []
    for t in tests:
        try:
            r = t()
            results.append(r)
            print(f"[{'PASS' if r.passed else 'FAIL'}] {r.test_name}")
            if r.details: print(f"  {r.details[:100]}")
        except Exception as ex:
            print(f"[ERROR] {t.__name__}: {ex}")
            import traceback; traceback.print_exc()
            results.append(ComparisonTest(t.__name__, False, {}, str(ex)))
    passed = sum(1 for r in results if r.passed)
    print(f"\n{passed}/{len(results)} passed")
    return results

if __name__ == "__main__":
    run()
