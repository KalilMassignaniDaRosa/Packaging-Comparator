import 'dart:io';
import 'package:flutter/material.dart';
import '../models/image_comparison_result.dart';
import '../models/difference.dart';
import 'camera_screen.dart';
import '../widgets/full_screen_swiper.dart';

class ResultScreen extends StatelessWidget {
  final ImageComparisonResult result;
  final File referenceImage;
  final File inspectionImage;

  const ResultScreen({
    super.key,
    required this.result,
    required this.referenceImage,
    required this.inspectionImage,
  });

  // Retorna o icone e a cor baseados no tipo tecnico do defeito
  Map<String, dynamic> _getDefectStyle(String type) {
    switch (type.toLowerCase()) {
      case 'contamination':
        return {'icon': Icons.bug_report, 'color': Colors.brown}; 

      case 'missing_text':
        return {'icon': Icons.abc, 'color': Colors.indigo}; 

      case 'color_variation':
        return {'icon': Icons.palette, 'color': Colors.purple}; 

      case 'print_error':
        return {'icon': Icons.print_disabled, 'color': Colors.teal}; 

      case 'alignment_issue':
        return {'icon': Icons.align_horizontal_center, 'color': Colors.blueGrey};

      case 'barcode_issue':
        return {'icon': Icons.qr_code_scanner, 'color': Colors.black87};

      case 'structural_damage':
        return {'icon': Icons.broken_image, 'color': Colors.redAccent}; 

      case 'graphic_error':
        return {'icon': Icons.image_not_supported, 'color': Colors.deepOrange}; 

      default:
        return {'icon': Icons.error_outline, 'color': Colors.grey};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Inspection Result'),
        backgroundColor: result.isApproved ? Colors.green : Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildVerdictBanner(),
            _buildMetricsCard(),
            _buildImagesComparison(context),
            _buildSummaryCard(),
            if (result.analysis.isNotEmpty) _buildAnalysisCard(),
            if (result.differences.isNotEmpty) _buildDifferencesSection(),
            _buildActionButtons(context),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildVerdictBanner() {
    final isApproved = result.isApproved;
    final color = isApproved ? Colors.green : Colors.red;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          Icon(
            isApproved ? Icons.check_circle : Icons.cancel,
            size: 80,
            color: Colors.white,
          ),
          const SizedBox(height: 16),
          Text(
            result.verdict.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Confidence: ${(result.confidence * 100).toStringAsFixed(1)}%',
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          if (result.recommendation.isNotEmpty) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      result.recommendation,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricsCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMetricItem('Total', result.metrics.totalDifferences.toString(), Colors.blue),
          _buildMetricItem('High', result.metrics.highSeverityCount.toString(), Colors.red),
          _buildMetricItem('Medium', result.metrics.mediumSeverityCount.toString(), Colors.orange),
          _buildMetricItem('Low', result.metrics.lowSeverityCount.toString(), Colors.green),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildImagesComparison(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(child: _buildImageCard(context, 'Reference', referenceImage, Colors.blue)),
          const SizedBox(width: 8),
          Expanded(child: _buildImageCard(context, 'Inspection', inspectionImage, Colors.orange)),
        ],
      ),
    );
  }

  Widget _buildImageCard(BuildContext context, String title, File image, Color accentColor) {
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: accentColor),
        ),
        const SizedBox(height: 8),
        Container(
          height: 150,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accentColor, width: 2),
          ),
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FullScreenImageSwiper(
                    images: [referenceImage, inspectionImage],
                    titles: ['Reference', 'Inspection'],
                    initialPage: title == 'Reference' ? 0 : 1,
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(image, fit: BoxFit.cover),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard() {
    return _buildCard(
      title: 'Summary',
      icon: Icons.summarize,
      color: Colors.blue,
      child: Text(result.summary, style: const TextStyle(fontSize: 16, height: 1.5)),
    );
  }

  Widget _buildAnalysisCard() {
    return _buildCard(
      title: 'Technical Analysis',
      icon: Icons.science,
      color: Colors.purple,
      child: Text(result.analysis, style: const TextStyle(fontSize: 14, height: 1.5)),
    );
  }

  Widget _buildDifferencesSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber, color: Colors.orange),
              const SizedBox(width: 8),
              Text(
                'Identified Differences (${result.differences.length})',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...result.differences.map(_buildDifferenceCard),
        ],
      ),
    );
  }

  Widget _buildDifferenceCard(Difference diff) {
    Color severityColor;
    switch (diff.severity.toLowerCase()) {
      case 'high': case 'alta': severityColor = Colors.red; break;
      case 'medium': case 'média': severityColor = Colors.orange; break;
      default: severityColor = Colors.blue;
    }

    final typeStyle = _getDefectStyle(diff.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: severityColor, width: 2),
        boxShadow: [
          BoxShadow(color: severityColor.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: severityColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  diff.severityLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Icon(typeStyle['icon'], color: typeStyle['color'], size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  diff.typeLabel,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: typeStyle['color']),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (diff.location.isNotEmpty)
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    diff.location,
                    style: TextStyle(fontSize: 13, color: Colors.grey[700], fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 6),
          Text(diff.description, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildCard({required String title, required IconData icon, required Color color, required Widget child}) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const CameraScreen()),
            (route) => false,
          );
        },
        icon: const Icon(Icons.refresh),
        label: const Text('New Inspection'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}