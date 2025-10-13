#!/usr/bin/env python3
"""
Process K6 load test results and generate comparative analysis.
"""

import json
import sys
from pathlib import Path
import pandas as pd
import numpy as np
from datetime import datetime
from typing import Dict, List, Any

def load_k6_results(results_dir: str) -> Dict[str, Dict[str, List[Dict]]]:
    """Load all K6 JSON results from directory."""
    results = {}
    results_path = Path(results_dir)
    
    if not results_path.exists():
        print(f"❌ Error: Directory {results_dir} not found")
        sys.exit(1)
    
    json_files = list(results_path.glob("*.json"))
    
    if not json_files:
        print(f"⚠️  Warning: No JSON files found in {results_dir}")
        return results
    
    for json_file in json_files:
        # Parse filename: service_scenario.json
        parts = json_file.stem.split('_')
        if len(parts) < 2:
            continue
            
        scenario = parts[-1]
        service = '_'.join(parts[:-1])
        
        if service not in results:
            results[service] = {}
        
        # Load K6 data (NDJSON format)
        with open(json_file, 'r') as f:
            data = []
            for line in f:
                line = line.strip()
                if line:
                    try:
                        data.append(json.loads(line))
                    except json.JSONDecodeError:
                        continue
            results[service][scenario] = data
    
    return results

def calculate_metrics(k6_data: List[Dict]) -> Dict[str, Any]:
    """Extract and calculate metrics from K6 data."""
    metrics = {
        'http_req_duration': [],
        'http_req_failed': [],
        'processing_duration': [],
        'throughput': [],
        'http_reqs': 0,
        'events_processed': 0,
    }
    
    for item in k6_data:
        if item.get('type') == 'Point':
            metric_name = item.get('metric')
            value = item['data'].get('value')
            
            if metric_name == 'http_req_duration':
                metrics['http_req_duration'].append(value)
            elif metric_name == 'http_req_failed':
                metrics['http_req_failed'].append(value)
            elif metric_name == 'processing_duration':
                metrics['processing_duration'].append(value)
            elif metric_name == 'throughput':
                metrics['throughput'].append(value)
            elif metric_name == 'http_reqs':
                metrics['http_reqs'] += 1
            elif metric_name == 'events_processed':
                metrics['events_processed'] += value
    
    # Calculate summary statistics
    summary = {}
    
    # HTTP Request Duration (latency)
    if metrics['http_req_duration']:
        durations = metrics['http_req_duration']
        summary['latency_p50'] = np.percentile(durations, 50)
        summary['latency_p95'] = np.percentile(durations, 95)
        summary['latency_p99'] = np.percentile(durations, 99)
        summary['latency_mean'] = np.mean(durations)
        summary['latency_std'] = np.std(durations)
        summary['latency_min'] = np.min(durations)
        summary['latency_max'] = np.max(durations)
    else:
        summary['latency_p50'] = 0
        summary['latency_p95'] = 0
        summary['latency_p99'] = 0
        summary['latency_mean'] = 0
        summary['latency_std'] = 0
        summary['latency_min'] = 0
        summary['latency_max'] = 0
    
    # Processing Duration (custom metric)
    if metrics['processing_duration']:
        proc_durations = metrics['processing_duration']
        summary['proc_duration_p50'] = np.percentile(proc_durations, 50)
        summary['proc_duration_p95'] = np.percentile(proc_durations, 95)
        summary['proc_duration_p99'] = np.percentile(proc_durations, 99)
        summary['proc_duration_mean'] = np.mean(proc_durations)
    else:
        summary['proc_duration_p50'] = 0
        summary['proc_duration_p95'] = 0
        summary['proc_duration_p99'] = 0
        summary['proc_duration_mean'] = 0
    
    # Throughput
    if metrics['throughput']:
        summary['throughput_mean'] = np.mean(metrics['throughput'])
        summary['throughput_p50'] = np.percentile(metrics['throughput'], 50)
        summary['throughput_p95'] = np.percentile(metrics['throughput'], 95)
    else:
        summary['throughput_mean'] = 0
        summary['throughput_p50'] = 0
        summary['throughput_p95'] = 0
    
    # Error rate
    if metrics['http_req_failed']:
        summary['error_rate'] = np.mean(metrics['http_req_failed'])
    else:
        summary['error_rate'] = 0.0
    
    # Request count
    summary['total_requests'] = metrics['http_reqs']
    summary['total_events'] = int(metrics['events_processed'])
    
    return summary

def generate_comparison_dataframe(all_results: Dict) -> pd.DataFrame:
    """Generate DataFrame with all test results."""
    rows = []
    
    for service, scenarios in all_results.items():
        for scenario, data in scenarios.items():
            if not data:
                continue
                
            metrics = calculate_metrics(data)
            row = {
                'service': service,
                'scenario': scenario,
                **metrics
            }
            rows.append(row)
    
    if not rows:
        return pd.DataFrame()
    
    df = pd.DataFrame(rows)
    
    # Classify services
    reactive_services = ['java-reactor', 'kotlin-flow', 'go-rxgo', 'python-rxpy']
    df['paradigm'] = df['service'].apply(
        lambda x: 'reactive' if x in reactive_services else 'imperative'
    )
    
    # Extract language
    lang_map = {
        'java-reactor': 'java',
        'java-imperative': 'java',
        'kotlin-flow': 'kotlin',
        'kotlin-imperative': 'kotlin',
        'go-rxgo': 'go',
        'go-imperative': 'go',
        'python-rxpy': 'python',
        'python-imperative': 'python',
    }
    df['language'] = df['service'].map(lang_map)
    
    return df

def print_comparison_report(df: pd.DataFrame):
    """Print detailed comparison report."""
    
    if df.empty:
        print("⚠️  No data to analyze")
        return
    
    print("\n" + "="*80)
    print("  REACTIVE PROGRAMMING COMPARISON - ANALYSIS REPORT")
    print("="*80 + "\n")
    
    # 1. INTRA-LANGUAGE COMPARISON (Reactive vs Imperative per language)
    print("1️⃣  INTRA-LANGUAGE COMPARISON (Reactive vs Imperative)")
    print("-" * 80)
    
    lang_map = {
        'java': ('java-reactor', 'java-imperative'),
        'kotlin': ('kotlin-flow', 'kotlin-imperative'),
        'go': ('go-rxgo', 'go-imperative'),
        'python': ('python-rxpy', 'python-imperative'),
    }
    
    for lang, (reactive, imperative) in lang_map.items():
        r_data = df[df['service'] == reactive]
        i_data = df[df['service'] == imperative]
        
        if r_data.empty and i_data.empty:
            continue
        
        print(f"\n📊 {lang.upper()}: {reactive} vs {imperative}")
        
        for scenario in sorted(df['scenario'].unique()):
            r_scenario = r_data[r_data['scenario'] == scenario]
            i_scenario = i_data[i_data['scenario'] == scenario]
            
            if not r_scenario.empty and not i_scenario.empty:
                r_p95 = r_scenario['latency_p95'].values[0]
                i_p95 = i_scenario['latency_p95'].values[0]
                
                if i_p95 > 0:
                    diff = ((r_p95 - i_p95) / i_p95) * 100
                    winner = reactive if r_p95 < i_p95 else imperative
                    symbol = "🏆" if abs(diff) > 10 else "✓"
                    
                    print(f"  {scenario:10s}: {reactive:20s} {r_p95:7.1f}ms | "
                          f"{imperative:20s} {i_p95:7.1f}ms | {symbol} {winner} ({abs(diff):.1f}%)")
    
    # 2. INTER-REACTIVE COMPARISON
    print("\n\n2️⃣  INTER-REACTIVE COMPARISON (Reactive frameworks)")
    print("-" * 80)
    
    reactive_services = ['java-reactor', 'kotlin-flow', 'go-rxgo', 'python-rxpy']
    
    for scenario in sorted(df['scenario'].unique()):
        print(f"\n📈 Scenario: {scenario}")
        scenario_data = df[
            (df['service'].isin(reactive_services)) & 
            (df['scenario'] == scenario)
        ].sort_values('latency_p95')
        
        if not scenario_data.empty:
            for idx, (_, row) in enumerate(scenario_data.iterrows(), 1):
                medal = ["🥇", "🥈", "🥉"][idx-1] if idx <= 3 else f"{idx}º"
                print(f"  {medal} {row['service']:20s} | "
                      f"P95: {row['latency_p95']:7.1f}ms | "
                      f"Mean: {row['latency_mean']:7.1f}ms | "
                      f"Throughput: {row['throughput_mean']:6.1f} ev/s")
    
    # 3. INTER-IMPERATIVE COMPARISON
    print("\n\n3️⃣  INTER-IMPERATIVE COMPARISON (Imperative implementations)")
    print("-" * 80)
    
    imperative_services = ['java-imperative', 'kotlin-imperative', 'go-imperative', 'python-imperative']
    
    for scenario in sorted(df['scenario'].unique()):
        print(f"\n📈 Scenario: {scenario}")
        scenario_data = df[
            (df['service'].isin(imperative_services)) & 
            (df['scenario'] == scenario)
        ].sort_values('latency_p95')
        
        if not scenario_data.empty:
            for idx, (_, row) in enumerate(scenario_data.iterrows(), 1):
                medal = ["🥇", "🥈", "🥉"][idx-1] if idx <= 3 else f"{idx}º"
                print(f"  {medal} {row['service']:20s} | "
                      f"P95: {row['latency_p95']:7.1f}ms | "
                      f"Mean: {row['latency_mean']:7.1f}ms | "
                      f"Throughput: {row['throughput_mean']:6.1f} ev/s")
    
    # 4. OVERALL COMPARISON
    print("\n\n4️⃣  OVERALL COMPARISON (All 8 services)")
    print("-" * 80)
    
    for scenario in sorted(df['scenario'].unique()):
        print(f"\n📈 Scenario: {scenario}")
        scenario_data = df[df['scenario'] == scenario].sort_values('latency_p95')
        
        if not scenario_data.empty:
            for idx, (_, row) in enumerate(scenario_data.iterrows(), 1):
                medal = ["🥇", "🥈", "🥉"][idx-1] if idx <= 3 else f"{idx}º"
                paradigm_icon = "🔄" if row['paradigm'] == 'reactive' else "⚙️ "
                print(f"  {medal} {paradigm_icon} {row['service']:20s} | "
                      f"P95: {row['latency_p95']:7.1f}ms | "
                      f"Error: {row['error_rate']*100:.2f}% | "
                      f"Throughput: {row['throughput_mean']:6.1f} ev/s")
    
    # 5. STATISTICAL SUMMARY
    print("\n\n5️⃣  STATISTICAL SUMMARY BY SERVICE")
    print("-" * 80)
    
    summary = df.groupby(['paradigm', 'service']).agg({
        'latency_p95': ['mean', 'std'],
        'latency_mean': 'mean',
        'throughput_mean': 'mean',
        'error_rate': 'mean'
    }).round(2)
    
    print(summary)
    
    print("\n" + "="*80 + "\n")

def main():
    if len(sys.argv) < 2:
        print("Usage: python3 process-results.py <results_directory>")
        sys.exit(1)
    
    results_dir = sys.argv[1]
    
    print(f"📂 Loading results from: {results_dir}")
    all_results = load_k6_results(results_dir)
    
    if not all_results:
        print("❌ No results found")
        sys.exit(1)
    
    print(f"✅ Loaded data for {len(all_results)} services")
    
    df = generate_comparison_dataframe(all_results)
    
    if df.empty:
        print("❌ No valid data to analyze")
        sys.exit(1)
    
    # Save CSV
    csv_path = Path(results_dir) / "summary.csv"
    df.to_csv(csv_path, index=False)
    print(f"💾 Summary saved to: {csv_path}")
    
    # Generate and print report (to console)
    print_comparison_report(df)
    
    # Save report to file
    import io
    import contextlib
    
    report_path = Path(results_dir) / "REPORT.txt"
    with open(report_path, 'w', encoding='utf-8') as f:
        # Capture print output
        with contextlib.redirect_stdout(f):
            print_comparison_report(df)
    
    print(f"💾 Report saved to: {report_path}")
    print(f"\n✅ Analysis complete!")

if __name__ == "__main__":
    main()





