import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/member2_provider.dart';

class ExpensesStatsScreen extends StatelessWidget {
  const ExpensesStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<Member2Provider>();
    final series = provider.monthlySeries(monthsCount: 6);
    final currentMonthTotal = provider.currentMonthExpenses();
    final consumption = provider.selectedVehicleConsumptionLPer100Km;
    final selectedCar = provider.selectedVehicle;

    final maxVal = series.fold<double>(
      0,
      (prev, e) => e.total > prev ? e.total : prev,
    );
    final chartMaxY = maxVal <= 0 ? 100.0 : (maxVal * 1.2);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses & Stats'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              title: const Text('Current Month Expenses'),
              subtitle: Text(
                selectedCar == null
                    ? 'All vehicles'
                    : '${selectedCar.brand} ${selectedCar.model}',
              ),
              trailing: Text(
                currentMonthTotal.toStringAsFixed(0),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Fuel Consumption'),
              trailing: Text(
                consumption == null
                    ? 'N/A'
                    : '${consumption.toStringAsFixed(1)} L/100km',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Last 6 Months (Maintenance vs Fuel)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
              child: SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    maxY: chartMaxY,
                    barTouchData: BarTouchData(enabled: true),
                    gridData: const FlGridData(show: true),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx < 0 || idx >= series.length) {
                              return const SizedBox.shrink();
                            }
                            final m = series[idx].month.month;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                '$m',
                                style: const TextStyle(fontSize: 11),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(series.length, (i) {
                      final point = series[i];
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: point.total,
                            width: 18,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                            rodStackItems: [
                              BarChartRodStackItem(
                                0,
                                point.maintenanceTotal,
                                Colors.blue,
                              ),
                              BarChartRodStackItem(
                                point.maintenanceTotal,
                                point.total,
                                Colors.orange,
                              ),
                            ],
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.square, size: 12, color: Colors.blue),
              SizedBox(width: 4),
              Text('Maintenance'),
              SizedBox(width: 16),
              Icon(Icons.square, size: 12, color: Colors.orange),
              SizedBox(width: 4),
              Text('Fuel'),
            ],
          ),
          const SizedBox(height: 16),
          ...series.reversed.map((point) {
            final label =
                '${point.month.year}-${point.month.month.toString().padLeft(2, '0')}';
            return Card(
              child: ListTile(
                title: Text(label),
                subtitle: Text(
                  'Maintenance: ${point.maintenanceTotal.toStringAsFixed(0)} • Fuel: ${point.fuelTotal.toStringAsFixed(0)}',
                ),
                trailing: Text(point.total.toStringAsFixed(0)),
              ),
            );
          }),
        ],
      ),
    );
  }
}