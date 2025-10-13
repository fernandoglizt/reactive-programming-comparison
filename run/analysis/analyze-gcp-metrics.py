#!/usr/bin/env python3
"""
Cloud Monitoring Metrics Analysis Script

Analyzes Cloud Monitoring metrics collected from GCP Cloud Run services.
Generates comprehensive reports comparing CPU, memory, latency, and request patterns.
"""

import json
import os
import sys
from datetime import datetime
from typing import Dict, List, Optional, Tuple
import statistics

class MetricsAnalyzer:
    def __init__(self, metrics_dir: str):
        self.metrics_dir = metrics_dir
        self.services = [
            "java-reactor", "java-imperative",
            "kotlin-flow", "kotlin-imperative", 
            "go-rxgo", "go-imperative",
            "python-rxpy", "python-imperative",
            "slow-io"
        ]
        self.metric_types = ["cpu", "memory", "latency", "requests"]
        self.results = {}
        
    def load_metrics_file(self, service: str, metric_type: str) -> Optional[Dict]:
        """Load metrics JSON file for a service and metric type."""
        filename = f"{service}_{metric_type}.json"
        filepath = os.path.join(self.metrics_dir, filename)
        
        if not os.path.exists(filepath):
            return None
            
        try:
            with open(filepath, 'r') as f:
                data = json.load(f)
                return data
        except (json.JSONDecodeError, IOError) as e:
            print(f"⚠️  Error loading {filename}: {e}")
            return None
    
    def extract_time_series_data(self, metrics_data: Dict, metric_name: str) -> List[float]:
        """Extract time series values from Cloud Monitoring API response."""
        values = []
        
        if 'timeSeries' not in metrics_data:
            return values
            
        for series in metrics_data['timeSeries']:
            if 'points' not in series:
                continue
                
            for point in series['points']:
                if 'value' in point and metric_name in point['value']:
                    try:
                        value = float(point['value'][metric_name])
                        values.append(value)
                    except (ValueError, TypeError):
                        continue
                        
        return values
    
    def analyze_cpu_metrics(self, service: str) -> Dict:
        """Analyze CPU utilization metrics."""
        data = self.load_metrics_file(service, "cpu")
        if not data:
            return {"available": False}
            
        cpu_values = self.extract_time_series_data(data, "doubleValue")
        
        if not cpu_values:
            return {"available": False}
            
        return {
            "available": True,
            "mean": statistics.mean(cpu_values),
            "median": statistics.median(cpu_values),
            "max": max(cpu_values),
            "min": min(cpu_values),
            "std": statistics.stdev(cpu_values) if len(cpu_values) > 1 else 0,
            "samples": len(cpu_values)
        }
    
    def analyze_memory_metrics(self, service: str) -> Dict:
        """Analyze memory utilization metrics."""
        data = self.load_metrics_file(service, "memory")
        if not data:
            return {"available": False}
            
        memory_values = self.extract_time_series_data(data, "doubleValue")
        
        if not memory_values:
            return {"available": False}
            
        return {
            "available": True,
            "mean": statistics.mean(memory_values),
            "median": statistics.median(memory_values),
            "max": max(memory_values),
            "min": min(memory_values),
            "std": statistics.stdev(memory_values) if len(memory_values) > 1 else 0,
            "samples": len(memory_values)
        }
    
    def analyze_latency_metrics(self, service: str) -> Dict:
        """Analyze request latency metrics."""
        data = self.load_metrics_file(service, "latency")
        if not data:
            return {"available": False}
            
        # Extract different latency percentiles
        p50_values = self.extract_time_series_data(data, "doubleValue")
        
        if not p50_values:
            return {"available": False}
            
        return {
            "available": True,
            "p50_mean": statistics.mean(p50_values),
            "p50_median": statistics.median(p50_values),
            "p50_max": max(p50_values),
            "p50_min": min(p50_values),
            "samples": len(p50_values)
        }
    
    def analyze_request_metrics(self, service: str) -> Dict:
        """Analyze request count metrics."""
        data = self.load_metrics_file(service, "requests")
        if not data:
            return {"available": False}
            
        request_values = self.extract_time_series_data(data, "int64Value")
        
        if not request_values:
            return {"available": False}
            
        return {
            "available": True,
            "total_requests": sum(request_values),
            "mean_requests_per_sample": statistics.mean(request_values),
            "max_requests_per_sample": max(request_values),
            "samples": len(request_values)
        }
    
    def analyze_all_metrics(self):
        """Analyze metrics for all services."""
        print("🔍 Analyzing Cloud Monitoring metrics...")
        
        for service in self.services:
            print(f"   → {service}")
            
            self.results[service] = {
                "cpu": self.analyze_cpu_metrics(service),
                "memory": self.analyze_memory_metrics(service),
                "latency": self.analyze_latency_metrics(service),
                "requests": self.analyze_request_metrics(service)
            }
    
    def generate_report(self) -> str:
        """Generate comprehensive metrics analysis report."""
        report = []
        report.append("╔════════════════════════════════════════════════════════════════╗")
        report.append("║              CLOUD MONITORING METRICS ANALYSIS                ║")
        report.append("╚════════════════════════════════════════════════════════════════╝")
        report.append("")
        report.append(f"📅 Analysis Date: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
        report.append(f"📂 Metrics Directory: {self.metrics_dir}")
        report.append("")
        
        # CPU Analysis
        report.append("🖥️  CPU UTILIZATION ANALYSIS")
        report.append("=" * 80)
        cpu_services = []
        for service, metrics in self.results.items():
            if metrics["cpu"]["available"]:
                cpu_data = metrics["cpu"]
                cpu_services.append((service, cpu_data["mean"], cpu_data["max"]))
        
        cpu_services.sort(key=lambda x: x[1])  # Sort by mean CPU
        
        for i, (service, mean_cpu, max_cpu) in enumerate(cpu_services, 1):
            emoji = "🥇" if i == 1 else "🥈" if i == 2 else "🥉" if i == 3 else f"{i}º"
            report.append(f"  {emoji} {service:<20} | Mean: {mean_cpu:6.2f}% | Max: {max_cpu:6.2f}%")
        
        report.append("")
        
        # Memory Analysis
        report.append("🧠 MEMORY UTILIZATION ANALYSIS")
        report.append("=" * 80)
        memory_services = []
        for service, metrics in self.results.items():
            if metrics["memory"]["available"]:
                memory_data = metrics["memory"]
                memory_services.append((service, memory_data["mean"], memory_data["max"]))
        
        memory_services.sort(key=lambda x: x[1])  # Sort by mean memory
        
        for i, (service, mean_mem, max_mem) in enumerate(memory_services, 1):
            emoji = "🥇" if i == 1 else "🥈" if i == 2 else "🥉" if i == 3 else f"{i}º"
            report.append(f"  {emoji} {service:<20} | Mean: {mean_mem:6.2f}% | Max: {max_mem:6.2f}%")
        
        report.append("")
        
        # Latency Analysis
        report.append("⏱️  LATENCY ANALYSIS")
        report.append("=" * 80)
        latency_services = []
        for service, metrics in self.results.items():
            if metrics["latency"]["available"]:
                latency_data = metrics["latency"]
                latency_services.append((service, latency_data["p50_mean"]))
        
        latency_services.sort(key=lambda x: x[1])  # Sort by mean latency
        
        for i, (service, mean_latency) in enumerate(latency_services, 1):
            emoji = "🥇" if i == 1 else "🥈" if i == 2 else "🥉" if i == 3 else f"{i}º"
            report.append(f"  {emoji} {service:<20} | Mean P50: {mean_latency:8.2f}ms")
        
        report.append("")
        
        # Request Analysis
        report.append("📊 REQUEST ANALYSIS")
        report.append("=" * 80)
        request_services = []
        for service, metrics in self.results.items():
            if metrics["requests"]["available"]:
                request_data = metrics["requests"]
                request_services.append((service, request_data["total_requests"], request_data["mean_requests_per_sample"]))
        
        request_services.sort(key=lambda x: x[1], reverse=True)  # Sort by total requests
        
        for i, (service, total_req, mean_req) in enumerate(request_services, 1):
            emoji = "🥇" if i == 1 else "🥈" if i == 2 else "🥉" if i == 3 else f"{i}º"
            report.append(f"  {emoji} {service:<20} | Total: {int(total_req):8d} | Mean/Sample: {mean_req:6.2f}")
        
        report.append("")
        
        # Service Availability Summary
        report.append("📋 SERVICE AVAILABILITY SUMMARY")
        report.append("=" * 80)
        for service in self.services:
            available_metrics = sum(1 for metric_type in self.metric_types 
                                  if self.results[service][metric_type]["available"])
            status = "✅" if available_metrics == len(self.metric_types) else "⚠️" if available_metrics > 0 else "❌"
            report.append(f"  {status} {service:<20} | {available_metrics}/{len(self.metric_types)} metrics available")
        
        report.append("")
        report.append("💡 INTERPRETATION NOTES")
        report.append("=" * 80)
        report.append("• CPU/Memory: Lower values indicate better resource efficiency")
        report.append("• Latency: Lower values indicate better response times")
        report.append("• Requests: Higher values indicate more traffic/load")
        report.append("• Services with fewer available metrics may have had limited activity")
        report.append("")
        
        return "\n".join(report)
    
    def save_detailed_results(self, output_file: str):
        """Save detailed results to JSON file."""
        detailed_results = {
            "analysis_timestamp": datetime.now().isoformat(),
            "metrics_directory": self.metrics_dir,
            "services": {}
        }
        
        for service, metrics in self.results.items():
            detailed_results["services"][service] = {
                "cpu": metrics["cpu"],
                "memory": metrics["memory"], 
                "latency": metrics["latency"],
                "requests": metrics["requests"]
            }
        
        with open(output_file, 'w') as f:
            json.dump(detailed_results, f, indent=2)
    
    def find_corresponding_results_dir(self) -> Optional[str]:
        """Find the corresponding results directory based on metrics timestamp."""
        import re
        
        # Extract timestamp from metrics directory path
        metrics_timestamp = os.path.basename(self.metrics_dir)
        
        # Look for results directory with similar timestamp pattern
        results_base = "./results"
        if not os.path.exists(results_base):
            return None
            
        # Find the most recent results directory
        results_dirs = []
        for item in os.listdir(results_base):
            item_path = os.path.join(results_base, item)
            if os.path.isdir(item_path) and re.match(r'\d{8}_\d{6}', item):
                results_dirs.append(item_path)
        
        if not results_dirs:
            return None
            
        # Sort by modification time and return the most recent
        results_dirs.sort(key=lambda x: os.path.getmtime(x), reverse=True)
        return results_dirs[0]

def main():
    if len(sys.argv) != 2:
        print("Usage: python3 analyze-gcp-metrics.py <metrics_directory>")
        print("")
        print("Example:")
        print("  python3 analyze-gcp-metrics.py ./metrics/20251013_200537")
        sys.exit(1)
    
    metrics_dir = sys.argv[1]
    
    if not os.path.exists(metrics_dir):
        print(f"❌ Error: Metrics directory not found: {metrics_dir}")
        sys.exit(1)
    
    analyzer = MetricsAnalyzer(metrics_dir)
    analyzer.analyze_all_metrics()
    
    # Generate and display report
    report = analyzer.generate_report()
    print(report)
    
    # Save detailed results in corresponding results directory
    results_dir = analyzer.find_corresponding_results_dir()
    if results_dir:
        detailed_file = os.path.join(results_dir, "metrics_analysis.json")
        report_file = os.path.join(results_dir, "METRICS_REPORT.txt")
        
        # Save JSON analysis
        analyzer.save_detailed_results(detailed_file)
        
        # Save text report
        with open(report_file, 'w') as f:
            f.write(report)
        
        print(f"💾 Detailed results saved to: {detailed_file}")
        print(f"📄 Metrics report saved to: {report_file}")
    else:
        # Fallback: save in current directory
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        detailed_file = f"metrics_analysis_{timestamp}.json"
        analyzer.save_detailed_results(detailed_file)
        print(f"💾 Detailed results saved to: {detailed_file}")
    
    print("")
    print("✅ Cloud Monitoring metrics analysis completed!")

if __name__ == "__main__":
    main()
