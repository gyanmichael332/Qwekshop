import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PopularDetailsPage extends StatefulWidget {
  final Map<String, dynamic> product;

  const PopularDetailsPage({super.key, required this.product});

  @override
  State<PopularDetailsPage> createState() => _PopularDetailsPageState();
}

class _PopularDetailsPageState extends State<PopularDetailsPage> {
  int _currentPage = 0;
  final PageController _pageController = PageController();

  Future<void> addToCart(BuildContext context, String userId, Map<String, dynamic> product) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('cart')
          .doc(product['id'])
          .set(product, SetOptions(merge: true));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Added to cart successfully")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error adding to cart: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    List images = widget.product['images'] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product['productName'] ?? ''),
        backgroundColor: Colors.orange,
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: ListView(
          children: [
            // Image slideshow
            SizedBox(
              height: 250,
              child: images.isNotEmpty
                  ? Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: images.length,
                    onPageChanged: (index) {
                      setState(() {
                        _currentPage = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      return Image.network(
                        images[index],
                        width: double.infinity,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
                  Positioned(
                    bottom: 10,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        images.length,
                            (index) => Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentPage == index ? 10 : 8,
                          height: _currentPage == index ? 10 : 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _currentPage == index
                                ? Colors.orange
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
                  : Container(
                height: 250,
                color: Colors.grey[200],
                child: const Icon(Icons.image, size: 100),
              ),
            ),

            // Product name
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                widget.product['productName'] ?? '',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),

            // Price
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                "GHS ${widget.product['price'] ?? ''}",
                style: const TextStyle(fontSize: 14, color: Colors.green),
              ),
            ),

            const SizedBox(height: 5),

            // Buttons Row
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 50,
                    decoration: const BoxDecoration(color: Colors.black),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Container(
                    height: 50,
                    decoration: const BoxDecoration(color: Colors.blue),
                  ),
                ),
              ],
            ),

            // Description
            const Padding(
              padding: EdgeInsets.only(top: 8.0, bottom: 8),
              child: Text(
                'Description',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),

            Text(
              widget.product['description'] ?? 'No description available.',
              style: const TextStyle(fontSize: 14),
            ),

            // Specifications
            if (widget.product['specifications'] != null &&
                widget.product['specifications'] is Map<String, dynamic> &&
                widget.product['specifications'].isNotEmpty) ...[
              const Text(
                'Specifications',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: widget.product['specifications'].entries.map<Widget>((entry) {
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 12.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle, color: Colors.orange, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  entry.key,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Text(
                                  entry.value is List
                                      ? (entry.value as List).join(', ')
                                      : entry.value.toString(),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (entry.key != widget.product['specifications'].keys.last)
                          Divider(height: 1, color: Colors.grey[300]),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ] else
              const Text(
                "No specifications available.",
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),

            const SizedBox(height: 20),

            // Add to Cart Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text(
                    "Add to Cart",
                    style: TextStyle(fontSize: 16),
                  ),
                  onPressed: () {
                    String? userId = FirebaseAuth.instance.currentUser?.uid;
                    if (userId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Please log in first")),
                      );
                      return;
                    }

                    addToCart(context, userId, {
                      'id': widget.product['id'],
                      ...widget.product,
                    });
                  }


              ),

            ),
          ],
        ),
      ),
    );
  }
}
