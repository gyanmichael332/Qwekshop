import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomepageDrawer extends StatefulWidget {
  const HomepageDrawer({super.key});

  @override
  State<HomepageDrawer> createState() => _HomepageDrawerState();
}

class _HomepageDrawerState extends State<HomepageDrawer> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: Column(
        children: [

          ListTile(
            leading: Text('Log Out'),
            onTap: (){
              FirebaseAuth.instance.signOut();
            },
          )


        ],
      ),
    );
  }
}
