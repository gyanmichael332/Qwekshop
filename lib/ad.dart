import 'package:flutter/material.dart';

class Ada extends StatefulWidget {
  const Ada({super.key});

  @override
  State<Ada> createState() => _AdaState();
}

class _AdaState extends State<Ada> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),


      body: ListView(
        children: [
          Container(
            height: 20,
            width: double.infinity,
          )
        ],
      ),
    );
  }
}
