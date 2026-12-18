const advice = {
  'Digital arrest': [
    'Someone may be posing as police. End the call. Do not transfer money for verification.',
    'कोई पुलिस बनकर ठगी कर रहा हो सकता है। कॉल काटें। जाँच के नाम पर पैसे न भेजें।',
    'ఎవరో పోలీసులమని మోసం చేస్తుండవచ్చు. కాల్ కట్ చేయండి. విచారణ కోసం డబ్బులు పంపకండి.',
  ],
  'Courier': [
    'A parcel notice may be fake. Check directly with the courier before paying.',
    'पार्सल का संदेश नकली हो सकता है। कूरियर से सीधे जाँच करें।',
    'పార్సెల్ సందేశం నకిలీ కావచ్చు. కొరియర్ సంస్థతో నేరుగా నిర్ధారించండి.',
  ],
  'Cashback': [
    'This reward may be fake. Do not pay to claim it.',
    'यह इनाम नकली हो सकता है। इसे पाने के लिए पैसे न दें।',
    'ఈ బహుమతి నకిలీ కావచ్చు. దాని కోసం డబ్బు చెల్లించకండి.',
  ],
  'Fake buyer': [
    'This request sends money. Do not enter a PIN to receive money.',
    'यह पैसे भेजने का अनुरोध है। पैसे पाने के लिए पिन न डालें।',
    'ఇది డబ్బు పంపే అభ్యర్థన. డబ్బు తీసుకోవడానికి పిన్ ఇవ్వకండి.',
  ],
  'Remote access': [
    'Stop screen sharing before you pay. Someone could see your PIN.',
    'स्क्रीन साझा करना बंद करें। कोई आपका पिन देख सकता है।',
    'స్క్రీన్ షేరింగ్ ఆపండి. ఇతరులకు మీ పిన్ కనిపించవచ్చు.',
  ],
  'KYC': [
    'Verify the request with your bank directly. Never share an OTP.',
    'बैंक से सीधे जाँच करें। ओटीपी साझा न करें।',
    'బ్యాంకుతో నేరుగా నిర్ధారించండి. ఓటీపీ చెప్పకండి.',
  ],
  'Investment': [
    'Promises of guaranteed profits can be misleading. Pause and verify.',
    'पक्के मुनाफे के दावे से सावधान रहें। पहले जाँच करें।',
    'ఖచ్చితమైన లాభం అని చెబితే అప్రమత్తంగా ఉండండి. ముందుగా తనిఖీ చేయండి.',
  ],
  'Unknown': [
    'We cannot verify this request. Check the recipient independently.',
    'इस अनुरोध की पुष्टि नहीं हुई। प्राप्तकर्ता की जाँच करें।',
    'ఈ అభ్యర్థన నిర్ధారణ కాలేదు. డబ్బు అందుకునే వ్యక్తిని తనిఖీ చేయండి.',
  ],
};
String warning(String label, int language, bool sharing) {
  final body = (advice[label] ?? advice['Unknown']!)[language];
  return sharing && label != 'Remote access'
      ? '$body ${advice['Remote access']![language]}'
      : body;
}
