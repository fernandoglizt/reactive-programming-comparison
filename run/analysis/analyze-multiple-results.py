#!/usr/bin/env python3
"""
Analyze multiple test result directories and calculate averages.
"""

import sys
import os
import json
import pandas as pd
import numpy as np
from pathlib import Path
from datetime import datetime
from typing import Dict, List, Any, Optional

def load_single_result(results_dir: str) -> Optional[Dict[str, Any]]:
    """Load results from a single test directory."""
    results_path = Path(results_dir)
    
    if not results_path.exists():
        print(f"❌ Directory {results_dir} not found")
        return None
    
    # Load summary.csv if it exists
    summary_file = results_path / "summary.csv"
    if not summary_file.exists():
        print(f"⚠️  Summary file not found in {results_dir}")
        return None
    
    try:
        df = pd.read_csv(summary_file)
        return {
            'directory': results_dir,
            'timestamp': results_path.name,
            'dataframe': df,
            'services': df['service'].unique().tolist(),
            'scenarios': df['scenario'].unique().tolist()
        }
    except Exception as e:
        print(f"❌ Error loading {results_dir}: {e}")
        return None

def calculate_averages(results_list: List[Dict[str, Any]]) -> pd.DataFrame:
    """Calculate averages across multiple test results."""
    if not results_list:
        return pd.DataFrame()
    
    # Combine all dataframes
    all_dfs = []
    for result in results_list:
        df = result['dataframe'].copy()
        df['test_run'] = result['timestamp']
        all_dfs.append(df)
    
    combined_df = pd.concat(all_dfs, ignore_index=True)
    
    # Calculate averages by service and scenario
    numeric_columns = ['latency_p50', 'latency_p95', 'latency_p99', 'latency_mean', 'latency_std',
                      'latency_min', 'latency_max', 'proc_duration_p50', 'proc_duration_p95',
                      'proc_duration_p99', 'proc_duration_mean', 'throughput_mean', 'throughput_p50',
                      'throughput_p95', 'error_rate', 'total_requests', 'total_events']
    
    # Group by service and scenario, calculate means
    avg_df = combined_df.groupby(['service', 'scenario']).agg({
        **{col: 'mean' for col in numeric_columns if col in combined_df.columns},
        'paradigm': 'first',
        'language': 'first'
    }).reset_index()
    
    # Calculate standard deviations for key metrics
    std_df = combined_df.groupby(['service', 'scenario']).agg({
        'throughput_mean': 'std',
        'latency_p95': 'std',
        'latency_mean': 'std',
        'error_rate': 'std'
    }).reset_index()
    
    # Add std suffix to columns
    std_df.columns = [f"{col}_std" if col in ['throughput_mean', 'latency_p95', 'latency_mean', 'error_rate'] 
                     else col for col in std_df.columns]
    
    # Merge averages with standard deviations
    final_df = pd.merge(avg_df, std_df, on=['service', 'scenario'], how='left')
    
    # Round numeric columns to 2 decimal places
    for col in final_df.columns:
        if final_df[col].dtype in ['float64', 'float32']:
            final_df[col] = final_df[col].round(2)
    
    return final_df

def generate_comparison_report(avg_df: pd.DataFrame, results_count: int) -> str:
    """Generate a comprehensive comparison report."""
    report = []
    report.append("╔════════════════════════════════════════════════════════════════╗")
    report.append("║              MULTIPLE TEST RESULTS ANALYSIS 📊               ║")
    report.append("╚════════════════════════════════════════════════════════════════╝")
    report.append(f"\n📅 Analysis Date: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    report.append(f"📊 Test Runs Analyzed: {results_count}")
    report.append(f"📈 Services: {len(avg_df['service'].unique())}")
    report.append(f"🎯 Scenarios: {', '.join(sorted(avg_df['scenario'].unique()))}")
    report.append("")
    
    # Overall throughput ranking
    overall_throughput = avg_df.groupby('service')['throughput_mean'].mean().sort_values(ascending=False)
    report.append("🏆 OVERALL THROUGHPUT RANKING (Average across all scenarios)")
    report.append("=" * 80)
    for i, (service, throughput) in enumerate(overall_throughput.items(), 1):
        emoji = "🥇" if i == 1 else "🥈" if i == 2 else "🥉" if i == 3 else f"{i}º"
        paradigm = avg_df[avg_df['service'] == service]['paradigm'].iloc[0]
        paradigm_emoji = "🔄" if paradigm == "reactive" else "⚙️"
        report.append(f"  {emoji} {paradigm_emoji} {service:<20} | {throughput:6.2f} ev/s")
    report.append("")
    
    # Intra-language comparisons
    languages = avg_df['language'].unique()
    for language in sorted(languages):
        lang_services = avg_df[avg_df['language'] == language]
        if len(lang_services['service'].unique()) >= 2:
            lang_throughput = lang_services.groupby('service')['throughput_mean'].mean().sort_values(ascending=False)
            report.append(f"📊 {language.upper()}: Reactive vs Imperative")
            report.append("-" * 60)
            for service, throughput in lang_throughput.items():
                paradigm = lang_services[lang_services['service'] == service]['paradigm'].iloc[0]
                paradigm_emoji = "🔄" if paradigm == "reactive" else "⚙️"
                report.append(f"  {paradigm_emoji} {service:<20} | {throughput:6.2f} ev/s")
            report.append("")
    
    # Scenario-by-scenario analysis
    scenarios = sorted(avg_df['scenario'].unique())
    for scenario in scenarios:
        scenario_data = avg_df[avg_df['scenario'] == scenario].sort_values('throughput_mean', ascending=False)
        report.append(f"📈 Scenario: {scenario}")
        report.append("-" * 60)
        for _, row in scenario_data.iterrows():
            paradigm_emoji = "🔄" if row['paradigm'] == "reactive" else "⚙️"
            throughput_std = row.get('throughput_mean_std', 0)
            std_str = f" (±{throughput_std:.2f})" if throughput_std > 0 else ""
            report.append(f"  {paradigm_emoji} {row['service']:<20} | {row['throughput_mean']:6.2f} ev/s{std_str}")
        report.append("")
    
    # Statistical summary
    report.append("📊 STATISTICAL SUMMARY")
    report.append("=" * 80)
    summary_stats = avg_df.groupby(['paradigm', 'service']).agg({
        'throughput_mean': ['mean', 'std'],
        'latency_p95': ['mean', 'std'],
        'error_rate': ['mean', 'std']
    }).round(2)
    
    for (paradigm, service), stats in summary_stats.iterrows():
        paradigm_emoji = "🔄" if paradigm == "reactive" else "⚙️"
        report.append(f"{paradigm_emoji} {service}")
        report.append(f"  Throughput: {stats[('throughput_mean', 'mean')]:6.2f} ± {stats[('throughput_mean', 'std')]:6.2f} ev/s")
        report.append(f"  Latency P95: {stats[('latency_p95', 'mean')]:6.2f} ± {stats[('latency_p95', 'std')]:6.2f} ms")
        report.append(f"  Error Rate: {stats[('error_rate', 'mean')]:6.4f} ± {stats[('error_rate', 'std')]:6.4f}")
        report.append("")
    
    return "\n".join(report)

def save_results(avg_df: pd.DataFrame, results_list: List[Dict[str, Any]], output_dir: str):
    """Save averaged results and analysis."""
    output_path = Path(output_dir)
    output_path.mkdir(parents=True, exist_ok=True)
    
    # Save averaged CSV
    avg_csv_path = output_path / "averaged_summary.csv"
    avg_df.to_csv(avg_csv_path, index=False)
    
    # Save detailed analysis
    analysis_path = output_path / "multiple_results_analysis.json"
    analysis_data = {
        "analysis_timestamp": datetime.now().isoformat(),
        "test_runs_count": len(results_list),
        "test_run_timestamps": [r['timestamp'] for r in results_list],
        "services": sorted(avg_df['service'].unique().tolist()),
        "scenarios": sorted(avg_df['scenario'].unique().tolist()),
        "languages": sorted(avg_df['language'].unique().tolist()),
        "overall_throughput_ranking": avg_df.groupby('service')['throughput_mean'].mean().sort_values(ascending=False).to_dict()
    }
    
    with open(analysis_path, 'w') as f:
        json.dump(analysis_data, f, indent=2)
    
    print(f"💾 Averaged results saved to: {avg_csv_path}")
    print(f"💾 Analysis data saved to: {analysis_path}")

def main():
    if len(sys.argv) < 2:
        print("Usage: python3 analyze-multiple-results.py <results_dir1> [results_dir2] ...")
        print("")
        print("Example:")
        print("  python3 analyze-multiple-results.py results/20251013_161906 results/20251014_020105 results/20251014_083022")
        sys.exit(1)
    
    # Load all results
    results_dirs = sys.argv[1:]
    results_list = []
    
    print("📂 Loading test results...")
    for results_dir in results_dirs:
        result = load_single_result(results_dir)
        if result:
            results_list.append(result)
            print(f"✅ Loaded: {results_dir}")
        else:
            print(f"❌ Failed to load: {results_dir}")
    
    if not results_list:
        print("❌ No valid results found!")
        sys.exit(1)
    
    print(f"\n📊 Analyzing {len(results_list)} test runs...")
    
    # Calculate averages
    avg_df = calculate_averages(results_list)
    
    # Generate report
    report = generate_comparison_report(avg_df, len(results_list))
    print(report)
    
    # Save results
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    output_dir = f"results/multiple_analysis_{timestamp}"
    save_results(avg_df, results_list, output_dir)
    
    # Save report
    report_path = Path(output_dir) / "MULTIPLE_RESULTS_REPORT.txt"
    with open(report_path, 'w') as f:
        f.write(report)
    
    print(f"\n📄 Detailed report saved to: {report_path}")
    print(f"📁 All results saved in: {output_dir}")
    print("\n✅ Multiple results analysis completed!")

if __name__ == "__main__":
    main()
