import 'dart:async';

import 'package:flutter/material.dart';

import '../models/transaction.dart';

import '../services/gemini_live_service.dart';

import '../services/ledger_service.dart';

import '../services/voice_service.dart';

class LiveScreen extends StatefulWidget {
  final String preferredLocale;

  const LiveScreen({
    super.key,
    this.preferredLocale = 'en_IN',
  });

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  final _voice = VoiceService();

  final _ledger = LedgerService();

  final _geminiLive = GeminiLiveService();

  final _input = TextEditingController();
  final _amountController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _descriptionController = TextEditingController();

  final _chatScrollController = ScrollController();

  bool _ready = false;

  bool _listening = false;

  bool _pending = false;

  bool _saving = false;

  bool _geminiLiveConnected = false;

  String _locale = 'en_IN';

  String _heard = '';

  String _status = 'Tap the microphone and speak a transaction.';

  double? _amount;

  bool? _income;

  String? _mode;
  String? _customerName;
  bool _collectingTransaction = false;
  bool _awaitingCustomerName = false;

  final List<Map<String, String>> _chat = [];

  bool get _isHindi => _locale == 'hi_IN';

  String _message(String english, String hindi) => _isHindi ? hindi : english;

  // Samsung phone and Mac must be on the same Wi-Fi network.

  // Mac Wi-Fi IP supplied by the user: 192.168.29.221

  static const String _geminiBackendUrl = 'ws\://192.168.29.221:8000/ws/live';

  @override
  void initState() {
    super.initState();

    _locale = widget.preferredLocale == 'hi_IN' ? 'hi_IN' : 'en_IN';

    _chat.add({
      'who': 'ai',
      'text': _message(
        'Hello! I am VaaniSetu. Tell me about a sale or expense. You can speak or type.',
        'नमस्कार! मैं वाणीसेतु हूँ। अपनी बिक्री या खर्च बताइए। आप बोल या लिख सकते हैं।',
      ),
    });

    _init();
  }

  Future<void> _init() async {
    final ok = await _voice.initialize();

    if (mounted) setState(() => _ready = ok);
  }

  @override
  void dispose() {
    _geminiLive.disconnect();

    _voice.dispose();

    _input.dispose();
    _amountController.dispose();
    _customerNameController.dispose();
    _descriptionController.dispose();

    _chatScrollController.dispose();

    super.dispose();
  }

  Future<void> _startGeminiLive() async {
    if (_geminiLiveConnected) return;

    try {
      if (_listening) {
        await _voice.stop();
      }

      setState(() {
        _listening = false;

        _status = 'Connecting to Gemini Live...';
      });

      _geminiLive.onStatus = (message) {
        if (!mounted) return;

        setState(() => _status = message);
      };

      _geminiLive.onInputTranscript = (text) {
        if (!mounted) return;
        setState(() => _heard = text);
        _handleInputText(text, fromLive: true);
      };

      _geminiLive.onOutputTranscript = (text) {
        if (!mounted) return;

        setState(() {
          _chat.add({'who': 'ai', 'text': text});
        });

        _scrollChatToLatest();
      };

      _geminiLive.onError = (message) {
        if (!mounted) return;

        setState(() => _status = message);
      };

      await _geminiLive.connect(
          backendUrl: _geminiBackendUrl, language: _locale);

      if (!mounted) return;

      setState(() {
        _geminiLiveConnected = true;

        _status = 'Gemini Live is listening. Speak naturally.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _geminiLiveConnected = false;

        _status = 'Gemini Live could not start: $error';
      });
    }
  }

  Future<void> _stopGeminiLive() async {
    await _geminiLive.disconnect();

    if (!mounted) return;

    setState(() {
      _geminiLiveConnected = false;

      _status = 'Gemini Live disconnected. Demo mode is still available.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VaaniSetu Live'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16, top: 14, bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0C8B53),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Center(
              child: Text(
                _geminiLiveConnected ? 'GEMINI LIVE' : 'DEMO MODE',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            color: const Color(0xFFE7F6EE),
            child: Text(
              _status,
              style: const TextStyle(
                color: Color(0xFF145B3A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              controller: _chatScrollController,
              padding: const EdgeInsets.all(16),
              children: [
                ..._chat.map(
                  (message) => Align(
                    alignment: message['who'] == 'user'
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      constraints: const BoxConstraints(maxWidth: 310),
                      decoration: BoxDecoration(
                        color: message['who'] == 'user'
                            ? const Color(0xFFDDF8E9)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Text(message['text'] ?? ''),
                    ),
                  ),
                ),
                if (_pending) _confirmationCard(),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: DropdownButton<String>(
                    value: _locale,
                    underline: const SizedBox(),
                    isDense: true,
                    items: const [
                      DropdownMenuItem(value: 'en_IN', child: Text('English')),
                      DropdownMenuItem(value: 'hi_IN', child: Text('हिन्दी')),
                    ],
                    onChanged: _geminiLiveConnected
                        ? null
                        : (value) {
                            if (value == null) return;

                            setState(() {
                              _locale = value;

                              _status = _message(
                                'Language changed to English.',
                                'भाषा हिन्दी में बदल दी गई है।',
                              );

                              _chat.add({
                                'who': 'ai',
                                'text': _message(
                                  'I will continue in English.',
                                  'अब मैं हिन्दी में बात करूँगा।',
                                ),
                              });
                            });

                            _scrollChatToLatest();
                          },
                  ),
                ),
                if (_heard.isNotEmpty)
                  Text(
                    'Heard: $_heard',
                    style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 12,
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        onSubmitted: (text) {
                          if (_geminiLiveConnected) {
                            final handled =
                                _handleInputText(text, fromLive: true);
                            if (!handled) {
                              _geminiLive.sendText(text);
                            }
                          } else {
                            _send(text);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: _message(
                            'Type: Sold goods for ₹500 via UPI',
                            'लिखें: UPI से ₹500 की बिक्री',
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF3F6F8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () {
                        final text = _input.text;
                        if (_geminiLiveConnected) {
                          _input.clear();
                          final handled =
                              _handleInputText(text, fromLive: true);
                          if (!handled && text.trim().isNotEmpty) {
                            _geminiLive.sendText(text);
                          }
                        } else {
                          _send(text);
                        }
                      },
                      icon: const Icon(Icons.send),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF00A85A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _geminiLiveConnected ? null : _toggleListen,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _listening
                          ? Colors.red
                          : _geminiLiveConnected
                              ? Colors.grey
                              : const Color(0xFF00A85A),
                    ),
                    child: Icon(
                      _listening ? Icons.stop : Icons.mic,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _geminiLiveConnected
                      ? 'Gemini Live microphone is active'
                      : _listening
                          ? _message('Listening… tap to stop',
                              'सुन रहा हूँ… रोकने के लिए टैप करें')
                          : _message('Tap to speak', 'बोलने के लिए टैप करें'),
                  style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _geminiLiveConnected ? null : _demoPhrase,
                  child: Text(_message(
                    'Try sample conversation',
                    'नमूना बातचीत आज़माएँ',
                  )),
                ),
                OutlinedButton.icon(
                  onPressed:
                      _geminiLiveConnected ? _stopGeminiLive : _startGeminiLive,
                  icon: Icon(
                    _geminiLiveConnected ? Icons.stop_circle : Icons.graphic_eq,
                  ),
                  label: Text(
                    _geminiLiveConnected
                        ? 'Stop Gemini Live'
                        : 'Start Gemini Live',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _scrollChatToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_chatScrollController.hasClients) return;

      final position = _chatScrollController.position;

      _chatScrollController.animateTo(
        position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
  }

  Widget _confirmationCard() {
    final amount = _amount ?? 0;
    final income = _income == true;
    final mode = _mode ?? '';
    return Card(
      color: const Color(0xFFFFF7E8),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _message('Confirm transaction', 'लेनदेन की पुष्टि करें'),
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xFF855300)),
            ),
            const SizedBox(height: 8),
            Text(
                '${income ? _message('Sale', 'बिक्री') : _message('Expense', 'खर्च')} • ₹${amount.toStringAsFixed(2)} • $mode'),
            const SizedBox(height: 8),
            TextField(
              controller: _customerNameController,
              decoration: InputDecoration(
                labelText: _message('Customer / supplier (optional)',
                    'ग्राहक / सप्लायर (वैकल्पिक)'),
              ),
            ),
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText:
                    _message('Description (optional)', 'विवरण (वैकल्पिक)'),
              ),
            ),
            const SizedBox(height: 10),
            Text(_message(
              'Check the details. Saving happens only after you confirm.',
              'विवरण जाँचें। आपकी पुष्टि के बाद ही लेनदेन सेव होगा।',
            )),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                            _pending = false;
                            _collectingTransaction = false;
                            _awaitingCustomerName = false;
                            _amount = null;
                            _income = null;
                            _mode = null;
                            _amountController.clear();
                            _customerNameController.clear();
                            _descriptionController.clear();
                          }),
                  child: Text(_message('Cancel', 'रद्द करें')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _confirm,
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF00A85A)),
                  child: Text(_saving
                      ? _message('Saving…', 'सेव हो रहा है…')
                      : _message('Confirm & save', 'पुष्टि करें और सेव करें')),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleListen() async {
    if (_listening) {
      await _voice.stop();

      if (mounted) setState(() => _listening = false);

      return;
    }

    if (!_ready) {
      setState(() => _status = _message(
            'Speech recognition is unavailable. Please use the text box.',
            'वॉइस पहचान उपलब्ध नहीं है। कृपया टेक्स्ट बॉक्स का उपयोग करें।',
          ));

      return;
    }

    setState(() {
      _listening = true;

      _status = _message('Listening…', 'सुन रहा हूँ…');
    });

    try {
      await _voice.listen(
        onResult: (text, done) {
          if (!mounted) return;

          setState(() => _heard = text);

          if (done) {
            setState(() => _listening = false);

            _send(text);
          }
        },
        localeId: _locale,
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _listening = false;

        _status = 'Could not start speech recognition: $error';
      });
    }
  }

  void _demoPhrase() {
    if (_isHindi) {
      _send('आज UPI से 500 रुपये की बिक्री हुई');
    } else {
      _send('I sold goods worth 500 rupees through UPI today');
    }
  }

  double? _extractAmount(String text) {
    final match = RegExp(
      r'(?:₹|rs\.?|rupees?|रुपये|रुपया)?\s*([0-9][0-9,]*(?:\.[0-9]+)?)',
      caseSensitive: false,
    ).firstMatch(text);

    if (match == null) return null;

    return double.tryParse(match.group(1)!.replaceAll(',', ''));
  }

  bool? _detectIncome(String text) {
    final lower = text.toLowerCase();

    final expenseWords = [
      'expense',
      'spent',
      'spend',
      'purchase',
      'bought',
      'paid',
      'खर्च',
      'खर्चा',
      'खरीदा',
      'खरीद',
      'भुगतान किया',
    ];

    final saleWords = [
      'sale',
      'sold',
      'sales',
      'income',
      'received',
      'बिक्री',
      'बेचा',
      'बेचे',
      'मिला',
      'प्राप्त',
    ];

    final hasExpense = expenseWords.any(lower.contains);

    final hasSale = saleWords.any(lower.contains);

    if (hasExpense == hasSale) return null;

    return hasSale;
  }

  String? _detectMode(String text) {
    final lower = text.toLowerCase();

    if (['cash', 'नकद', 'कैश'].any(lower.contains)) return 'Cash';

    if (['upi', 'यूपीआई'].any(lower.contains)) return 'UPI';

    if (['card', 'कार्ड'].any(lower.contains)) return 'Card';

    if (['bank', 'बैंक'].any(lower.contains)) return 'Bank';

    return null;
  }

  void _send(String text) {
    _input.clear();
    final handled = _handleInputText(text, fromLive: false);
    if (!handled && text.trim().isNotEmpty) {
      setState(() => _chat.add({
            'who': 'ai',
            'text': _message(
              'Tell me a sale or expense with its amount and payment mode.',
              'कृपया बिक्री या खर्च की रकम और भुगतान का तरीका बताइए।',
            ),
          }));
      _scrollChatToLatest();
    }
  }

  bool _isSkipName(String text) {
    final value = text.toLowerCase().trim();
    return [
      'skip',
      'no',
      'no name',
      'none',
      'not now',
      'नहीं',
      'नही',
      'छोड़ो',
      'छोड़ो',
      'नाम नहीं',
      'नाम मत लिखो',
      'कोई नाम नहीं',
    ].any((word) => value == word || value.contains(word));
  }

  Future<void> _askNextDetail({required bool fromLive}) async {
    String? question;
    if (_amount == null || _amount! <= 0) {
      question = _message('What is the transaction amount in rupees?',
          'लेनदेन की रकम कितनी रुपये है?');
    } else if (_income == null) {
      question =
          _message('Is this a sale or an expense?', 'यह बिक्री है या खर्च?');
    } else if (_mode == null) {
      question = _message('How was it paid: Cash, UPI, Card or Bank?',
          'भुगतान कैसे हुआ: नकद, UPI, कार्ड या बैंक?');
    } else if (!_awaitingCustomerName && _customerName == null) {
      _awaitingCustomerName = true;
      question = _message(
        'Would you like to record the customer or supplier name? Say the name, or say skip. This is optional.',
        'क्या आप ग्राहक या सप्लायर का नाम दर्ज करना चाहेंगे? नाम बताइए या छोड़ने के लिए कहिए। यह वैकल्पिक है।',
      );
    } else {
      _awaitingCustomerName = false;
      setState(() {
        _collectingTransaction = false;
        _pending = true;
        _chat.add({
          'who': 'ai',
          'text': _message(
            'Please review the transaction below. Press Confirm & save only if the details are correct.',
            'कृपया नीचे लेनदेन जाँचें। विवरण सही होने पर ही पुष्टि करें और सेव करें।',
          ),
        });
      });
      _scrollChatToLatest();
      return;
    }

    if (question == null) return;
    if (fromLive && _geminiLiveConnected) {
      await _geminiLive.sendText(question);
    } else {
      if (mounted) {
        setState(() => _chat.add({'who': 'ai', 'text': question!}));
        _scrollChatToLatest();
      }
      await _voice.speak(question, localeId: _locale);
    }
  }

  bool _handleInputText(String text, {required bool fromLive}) {
    final value = text.trim();
    if (value.isEmpty) return false;

    if (_pending) {
      final lower = value.toLowerCase();
      if (['yes', 'confirm', 'save', 'हाँ', 'हां', 'जी', 'पुष्टि']
          .any(lower.contains)) {
        _confirm();
        return true;
      }
      if (['no', 'cancel', 'नहीं', 'रद्द'].any(lower.contains)) {
        setState(() {
          _pending = false;
          _collectingTransaction = false;
          _amount = null;
          _income = null;
          _mode = null;
        });
        return true;
      }
      return false;
    }

    setState(() => _chat.add({'who': 'user', 'text': value}));

    if (_awaitingCustomerName) {
      _customerName = _isSkipName(value) ? '' : value;
      _customerNameController.text = _customerName!;
      _awaitingCustomerName = false;
      unawaited(_askNextDetail(fromLive: fromLive));
      _scrollChatToLatest();
      return true;
    }

    final amount = _extractAmount(value);
    final income = _detectIncome(value);
    final mode = _detectMode(value);

    if (!_collectingTransaction) {
      // Only start a ledger draft when the utterance contains transaction
      // evidence (an amount, a sale/expense word, or a payment mode).
      if (amount == null && income == null && mode == null) {
        _scrollChatToLatest();
        return false;
      }
      _collectingTransaction = true;
      _customerName = null;
      _customerNameController.clear();
      _descriptionController.clear();
    }

    if (amount != null && amount > 0) {
      _amount = amount;
      _amountController.text =
          amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2);
    }
    if (income != null) _income = income;
    if (mode != null) _mode = mode;

    unawaited(_askNextDetail(fromLive: fromLive));
    _scrollChatToLatest();
    return true;
  }

  Future<void> _confirm() async {
    if (_saving ||
        _amount == null ||
        _amount! <= 0 ||
        _income == null ||
        _mode == null) {
      return;
    }

    setState(() => _saving = true);

    final amount = _amount!;

    final item = BusinessTransaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _income! ? 'Voice-recorded sale' : 'Voice-recorded expense',
      category: _income! ? 'Sales' : 'Operations',
      amount: amount,
      isIncome: _income!,
      mode: _mode!,
      createdAt: DateTime.now(),
      customerName: _customerNameController.text.trim().isEmpty
          ? null
          : _customerNameController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
    );

    try {
      await _ledger.addTransaction(item);

      if (!mounted) return;

      setState(() {
        _pending = false;

        _saving = false;

        _status = _message(
          'Transaction saved successfully to your ledger.',
          'लेनदेन सफलतापूर्वक आपके लेजर में सेव हो गया।',
        );

        _chat.add({
          'who': 'ai',
          'text': _message(
            'Saved: ₹${amount.toStringAsFixed(0)}. You can now see it in the Ledger tab.',
            'सेव हो गया: ₹${amount.toStringAsFixed(0)}। अब यह लेजर टैब में दिखाई देगा।',
          ),
        });

        _amount = null;

        _income = null;

        _mode = null;
        _collectingTransaction = false;
        _awaitingCustomerName = false;
        _customerName = null;
        _amountController.clear();
        _customerNameController.clear();
        _descriptionController.clear();
      });

      _scrollChatToLatest();

      await _voice.speak(
        _message(
          'Transaction saved successfully.',
          'लेनदेन सफलतापूर्वक सेव हो गया।',
        ),
        localeId: _locale,
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;

        _status = _message(
          'The transaction could not be saved. Please try again.',
          'लेनदेन सेव नहीं हो पाया। कृपया फिर कोशिश करें।',
        );

        _chat.add({
          'who': 'ai',
          'text': 'Save failed: $error',
        });
      });

      _scrollChatToLatest();
    }
  }
}
