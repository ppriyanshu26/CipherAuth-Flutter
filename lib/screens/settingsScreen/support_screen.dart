import 'package:flutter/material.dart';
import '../../utils/ui/support_helpers.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => SupportScreenState();
}

class SupportScreenState extends State<SupportScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support'), scrolledUnderElevation: 0),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).padding.bottom + 16),
        children: [
          const Text('Need Help?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          const Text('Contact me for support or view the policies', style: TextStyle(fontSize: 16)),
          const SizedBox(height: 24),
          Card(
            child: ExpansionTile(
              leading: const Icon(Icons.email),
              title: const Text('Email Support'),
              subtitle: const Text('Send me an email'),
              children: [
                supportTileData([
                  const Text('Email me at:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const SelectableText('cipherauth@proton.me'),
                  const SizedBox(height: 8),
                  const Text('ProtonMail is an open-source end-to-end encrypted email service - the mails can only be viewed on the sender\'s and the receiver\'s accounts. Not even Proton can access them - the same privacy first policy followed by CipherAuth.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              leading: const Icon(Icons.description),
              title: const Text('Privacy Policy'),
              subtitle: const Text('View the privacy policy'),
              children: [
                supportTileData([
                  const SelectableText('Privacy Policy', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  supportPolicySection(
                    'License Model',
                    'CipherAuth is source-available software. See the LICENSE file for usage and redistribution terms.'),
                  const SizedBox(height: 12),
                  supportPolicySection(
                    'Data Storage',
                    'All data is stored locally on your device. The app uses AES-256-GCM encryption for all sensitive information. No cloud upload.',
                  ),
                  const SizedBox(height: 12),
                  supportPolicySection(
                    'What The App Stores',
                    '• Encrypted Passwords & TOTP credentials \n• Biometric settings \n• Theme preferences',
                  ),
                  const SizedBox(height: 12),
                  supportPolicySection(
                    'What The App Doesn\'t Collect',
                    '✗ No login information \n✗ No personal data \n✗ No analytics/tracking \n✗ No cloud sync',
                  ),
                  const SizedBox(height: 12),
                  supportPolicySection(
                    'Synchronization',
                    'Local network only (same WiFi band). Encrypted data transmission. Both devices must have same master password. No internet involved.',
                  ),
                  const SizedBox(height: 12),
                  supportPolicySection(
                    'Your Rights',
                    'Export, delete, or reset your data anytime. Full control.',
                  ),
                  const SizedBox(height: 12),
                  supportPolicySection(
                    'Permissions',
                    '1. Storage: Used to save exported CSVs to Downloads and to browse QR images when you use the QR import flow; the app never transmits or reads any other files.\n2. Camera: Needed only for scanning QR codes when you add credentials; nothing is stored or shared.\n3. Network access: Required for local sync feature to discover other devices over your LAN and exchange encrypted data; there is no internet upload.\n4. Biometric auth: Used only if you enable biometric unlock.\n5. Autofill: Used to fill your usernames and passwords in other apps.',
                  ),
                  const SizedBox(height: 12),
                  supportPolicySection(
                    'Distribution Channels',
                    'CipherAuth app behavior is the same whether installed from GitHub Releases, Microsoft Store, or Google Play. Store/platform providers may process store-level telemetry under their own privacy policies.',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Policy Files',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  supportLinkButton(this,'https://github.com/ppriyanshu26/CipherAuth-Flutter/blob/main/LICENSE'),
                  const SizedBox(height: 8),
                  supportLinkButton(this, 'https://gist.github.com/ppriyanshu26/b9c863813ee032a9ffd9f94ff1f78aee'),
                  const SizedBox(height: 12),
                  const Text('This app is designed with privacy in mind. If you have any questions or concerns about the policies, please contact me.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              leading: const Icon(Icons.gavel),
              title: const Text('Terms of Service'),
              subtitle: const Text('View the terms and conditions'),
              children: [
                supportTileData([
                  const SelectableText('Terms of Service', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  const SelectableText('By using CipherAuth, you agree to the terms of service. This application is provided "as is" without any warranties. You are responsible for maintaining the security of your master password. The safety of your DIGITAL IDENTITY is solely your responsibility.'),
                  const SizedBox(height: 12),
                  const SelectableText('Source code is provided for transparency and learning. Reuse, redistribution, and derivative standalone releases require prior written permission. As everything is stored locally and there is no account system, there are no account-related user obligations. The main responsibility is to keep your master password secure, as it is the key to your credentials.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              leading: const Icon(Icons.handshake),
              title: const Text('Feedback & Contributions'),
              subtitle: const Text('Suggestions and permission requests'),
              children: [
                supportTileData([
                  const Text('Source-Available Notice', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  const SelectableText('CipherAuth is source-available. You may review the code for transparency and learning, but redistribution, relicensing, or publishing modified builds requires prior written permission.\n\nFor feature requests, bug reports, business licensing, or collaboration inquiries, use the repository and email below:'),
                  const SizedBox(height: 4),
                  supportLinkButton(this, 'https://github.com/ppriyanshu26/CipherAuth-Flutter'),
                  const SizedBox(height: 12),
                  const Text('Contact me at:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const SelectableText('cipherauth@proton.me'),
                  const SizedBox(height: 12),
                  const Text('Thankyou for using CipherAuth! I look forward to hearing from you!', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
