import 'dart:io';
import 'package:flutter/material.dart';

class FullScreenImageSwiper extends StatefulWidget {
  final List<File> images;
  final List<String> titles;
  final int initialPage;

  const FullScreenImageSwiper({
    super.key,
    required this.images,
    required this.titles,
    this.initialPage = 0,
  });

  @override
  State<FullScreenImageSwiper> createState() => _FullScreenImageSwiperState();
}

class _FullScreenImageSwiperState extends State<FullScreenImageSwiper> {
  late PageController _pageController;
  late int _currentPage;
  // Controle de performance e gestos
  bool _isZooming = false; 

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _pageController = PageController(initialPage: widget.initialPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            // Desativa o swipe se estiver com zoom para nao conflitar
            physics: _isZooming ? const NeverScrollableScrollPhysics() : const BouncingScrollPhysics(),
            itemCount: widget.images.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              return InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                onInteractionStart: (_) => setState(() => _isZooming = true),
                onInteractionEnd: (_) => setState(() => _isZooming = false),
                child: Image.file(
                  widget.images[index],
                  fit: BoxFit.contain,
                ),
              );
            },
          ),

          // Top Bar com Blur/Transparencia
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.black.withOpacity(0.5),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.titles[_currentPage],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Indicador de pagina otimizado
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(widget.images.length, (index) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentPage == index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: _currentPage == index ? Colors.blue : Colors.grey[600],
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                const Text(
                  '← Swipe to compare →',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}