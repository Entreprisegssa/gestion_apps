import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerLoadingList extends StatelessWidget {
  final int itemCount;
  final double itemHeight;
  final EdgeInsetsGeometry padding;
  final double roundWidet;

  const ShimmerLoadingList({
    Key? key,
    this.itemCount = 5,
    this.itemHeight = 100.0,
    this.padding = const EdgeInsets.symmetric(vertical: 8.0),
    this.roundWidet = 8.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        padding: padding,
        itemCount: itemCount,
        itemBuilder: (_, __) => Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Container(
            height: itemHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(roundWidet),
            ),
          ),
        ),
      ),
    );
  }
}

class ShimmerLoadingGrid extends StatelessWidget {
  final int itemCount;
  final double itemHeight;
  final int crossAxisCount;
  final double childAspectRatio;
  final EdgeInsetsGeometry padding;
    final double roundWidet;

  const ShimmerLoadingGrid({
    Key? key,
    this.itemCount = 6,
    this.itemHeight = 150.0,
    this.crossAxisCount = 2,
    this.childAspectRatio = 0.8,
    this.padding = const EdgeInsets.all(8.0),
      this.roundWidet = 8.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: GridView.builder(
        padding: padding,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: childAspectRatio,
          mainAxisSpacing: 8.0,
          crossAxisSpacing: 8.0,
        ),
        itemCount: itemCount,
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(roundWidet),
          ),
        ),
      ),
    );
  }
}