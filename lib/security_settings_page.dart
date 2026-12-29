import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecuritySettingsPage extends StatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  State<SecuritySettingsPage> createState() => _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends State<SecuritySettingsPage> {
  bool isPinEnabled = false;
  bool isLoading = true;
  String? securityQuestion;

  final List<String> securityQuestions = [
    'Nama hewan peliharaan pertama?',
    'Makanan favorit?',
    'Nama kota kelahiran?',
    'Nama sekolah dasar?',
    'Warna favorit?',
    'Nama guru favorit?',
    'Hobi favorit?',
    'Nama ibu kandung?',
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isPinEnabled = prefs.getBool('pin_enabled') ?? false;
      securityQuestion = prefs.getString('security_question');
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        title: const Text('Security', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFAFCBEE)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // PIN Lock Section
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1C1E),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFAFCBEE).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.lock,
                              color: Color(0xFFAFCBEE),
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'PIN Lock',
                                  style: TextStyle(
                                    color: const Color(0xFFFFFFFF),
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isPinEnabled
                                      ? 'PIN aktif - Aplikasi terlindungi'
                                      : 'Lindungi aplikasi dengan PIN',
                                  style: TextStyle(
                                    color: const Color(0xFFA1A1A6),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: isPinEnabled,
                            onChanged: (value) => _togglePin(value),
                            activeColor: const Color(0xFFAFCBEE),
                          ),
                        ],
                      ),
                      if (isPinEnabled) ...[
                        const SizedBox(height: 16),
                        const Divider(color: const Color(0xFFA1A1A6)),
                        const SizedBox(height: 16),
                        
                        // Security Question Info
                        if (securityQuestion != null)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF19D600).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFF19D600).withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.verified_user,
                                  color: Color(0xFF19D600),
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Pertanyaan Keamanan Aktif',
                                        style: TextStyle(
                                          color: Color(0xFF19D600),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        securityQuestion!,
                                        style: TextStyle(
                                          color: const Color(0xFFA1A1A6),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        
                        const SizedBox(height: 16),
                        
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _changePin,
                            icon: const Icon(Icons.edit, color: const Color(0xFF000000)),
                            label: const Text(
                              'Ubah PIN',
                              style: TextStyle(
                                color: const Color(0xFF000000),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFAFCBEE),
                              padding: const EdgeInsets.symmetric(vertical: 14)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Info
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFAFCBEE).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFAFCBEE).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Color(0xFFAFCBEE),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'PIN dan pertanyaan keamanan akan diminta setiap kali membuka aplikasi. Pertanyaan keamanan digunakan jika lupa PIN.',
                          style: TextStyle(
                            color: const Color(0xFFA1A1A6),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _togglePin(bool value) async {
    if (value) {
      // Enable PIN - Ask to create PIN and security question
      final result = await _showPinAndSecuritySetup();
      if (result != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_pin', result['pin']);
        await prefs.setString('security_question', result['question']);
        await prefs.setString('security_answer', result['answer'].toString().toLowerCase());
        await prefs.setBool('pin_enabled', true);
        
        setState(() {
          isPinEnabled = true;
          securityQuestion = result['question'];
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ PIN dan pertanyaan keamanan berhasil diatur'),
              backgroundColor: Color(0xFF19D600),
            ),
          );
        }
      }
    } else {
      // Disable PIN - Verify first
      final prefs = await SharedPreferences.getInstance();
      final currentPin = prefs.getString('user_pin') ?? '';
      
      final verified = await _showPinVerifyDialog(currentPin);
      if (verified) {
        await prefs.setBool('pin_enabled', false);
        setState(() => isPinEnabled = false);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PIN dinonaktifkan'),
              backgroundColor: Color(0xFF19D600),
            ),
          );
        }
      }
    }
  }

  Future<void> _changePin() async {
    final prefs = await SharedPreferences.getInstance();
    final currentPin = prefs.getString('user_pin') ?? '';
    
    // Verify old PIN first
    final verified = await _showPinVerifyDialog(currentPin);
    if (!verified) return;
    
    // Set new PIN
    final newPin = await _showPinSetupDialog(isChange: true);
    if (newPin != null) {
      await prefs.setString('user_pin', newPin);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ PIN berhasil diubah'),
            backgroundColor: Color(0xFF19D600),
          ),
        );
      }
    }
  }

  Future<Map<String, dynamic>?> _showPinAndSecuritySetup() async {
    String pin = '';
    String confirmPin = '';
    bool isConfirming = false;
    String? selectedQuestion;
    String answer = '';
    bool isSettingSecurityQuestion = false;

    return await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          if (isSettingSecurityQuestion) {
            // Security Question Setup Screen
            return AlertDialog(
              backgroundColor: const Color(0xFF1C1C1E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text(
                'Pertanyaan Keamanan',
                style: TextStyle(color: const Color(0xFFFFFFFF)),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pilih pertanyaan yang mudah kamu ingat',
                      style: TextStyle(color: const Color(0xFFA1A1A6), fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedQuestion,
                      decoration: const InputDecoration(
                        labelText: 'Pertanyaan',
                        border: OutlineInputBorder(),
                      ),
                      items: securityQuestions.map((q) {
                        return DropdownMenuItem(value: q, child: Text(q));
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() => selectedQuestion = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Jawaban',
                        hintText: 'Masukkan jawaban',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => answer = value,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal', style: TextStyle(color: const Color(0xFFA1A1A6))),
                ),
                TextButton(
                  onPressed: () {
                    if (selectedQuestion != null && answer.isNotEmpty) {
                      Navigator.pop(context, {
                        'pin': pin,
                        'question': selectedQuestion,
                        'answer': answer,
                      });
                    }
                  },
                  child: const Text('Simpan', style: TextStyle(color: Color(0xFFAFCBEE))),
                ),
              ],
            );
          }
          
          // PIN Setup Screen
          return AlertDialog(
            backgroundColor: const Color(0xFF1C1C1E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              isConfirming ? 'Konfirmasi PIN' : 'Buat PIN',
              style: const TextStyle(color: const Color(0xFFFFFFFF)),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isConfirming
                      ? 'Masukkan PIN lagi untuk konfirmasi'
                      : 'Masukkan 4 digit PIN',
                  style: TextStyle(color: const Color(0xFFA1A1A6)),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    4,
                    (index) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (isConfirming ? confirmPin.length : pin.length) > index
                            ? const Color(0xFFAFCBEE)
                            : const Color(0xFF38383A),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    ...List.generate(9, (i) => i + 1).map(
                      (num) => _buildNumberButton(
                        num.toString(),
                        () {
                          if (isConfirming) {
                            if (confirmPin.length < 4) {
                              setDialogState(() => confirmPin += num.toString());
                              if (confirmPin.length == 4) {
                                if (pin == confirmPin) {
                                  // PIN matched, now setup security question
                                  setDialogState(() => isSettingSecurityQuestion = true);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('PIN tidak cocok! Coba lagi.'),
                                      backgroundColor: Color(0xFFEF4444),
                                    ),
                                  );
                                  setDialogState(() {
                                    pin = '';
                                    confirmPin = '';
                                    isConfirming = false;
                                  });
                                }
                              }
                            }
                          } else {
                            if (pin.length < 4) {
                              setDialogState(() => pin += num.toString());
                              if (pin.length == 4) {
                                setDialogState(() => isConfirming = true);
                              }
                            }
                          }
                        },
                      ),
                    ),
                    const SizedBox(),
                    _buildNumberButton('0', () {
                      if (isConfirming) {
                        if (confirmPin.length < 4) {
                          setDialogState(() => confirmPin += '0');
                          if (confirmPin.length == 4) {
                            if (pin == confirmPin) {
                              setDialogState(() => isSettingSecurityQuestion = true);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('PIN tidak cocok! Coba lagi.'),
                                  backgroundColor: Color(0xFFEF4444),
                                ),
                              );
                              setDialogState(() {
                                pin = '';
                                confirmPin = '';
                                isConfirming = false;
                              });
                            }
                          }
                        }
                      } else {
                        if (pin.length < 4) {
                          setDialogState(() => pin += '0');
                          if (pin.length == 4) {
                            setDialogState(() => isConfirming = true);
                          }
                        }
                      }
                    }),
                    _buildNumberButton('⌫', () {
                      if (isConfirming) {
                        if (confirmPin.isNotEmpty) {
                          setDialogState(() => confirmPin = confirmPin.substring(0, confirmPin.length - 1));
                        }
                      } else {
                        if (pin.isNotEmpty) {
                          setDialogState(() => pin = pin.substring(0, pin.length - 1));
                        }
                      }
                    }),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal', style: TextStyle(color: const Color(0xFFA1A1A6))),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<String?> _showPinSetupDialog({bool isChange = false}) async {
    String pin = '';
    String confirmPin = '';
    bool isConfirming = false;

    return await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1C1C1E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            isConfirming ? 'Konfirmasi PIN' : (isChange ? 'PIN Baru' : 'Buat PIN'),
            style: const TextStyle(color: const Color(0xFFFFFFFF)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isConfirming
                    ? 'Masukkan PIN lagi untuk konfirmasi'
                    : 'Masukkan 4 digit PIN',
                style: TextStyle(color: const Color(0xFFA1A1A6)),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  4,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (isConfirming ? confirmPin.length : pin.length) > index
                          ? const Color(0xFFAFCBEE)
                          : const Color(0xFF38383A),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  ...List.generate(9, (i) => i + 1).map(
                    (num) => _buildNumberButton(
                      num.toString(),
                      () {
                        if (isConfirming) {
                          if (confirmPin.length < 4) {
                            setDialogState(() => confirmPin += num.toString());
                            if (confirmPin.length == 4) {
                              if (pin == confirmPin) {
                                Navigator.pop(context, pin);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('PIN tidak cocok! Coba lagi.'),
                                    backgroundColor: Color(0xFFEF4444),
                                  ),
                                );
                                setDialogState(() {
                                  pin = '';
                                  confirmPin = '';
                                  isConfirming = false;
                                });
                              }
                            }
                          }
                        } else {
                          if (pin.length < 4) {
                            setDialogState(() => pin += num.toString());
                            if (pin.length == 4) {
                              setDialogState(() => isConfirming = true);
                            }
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(),
                  _buildNumberButton('0', () {
                    if (isConfirming) {
                      if (confirmPin.length < 4) {
                        setDialogState(() => confirmPin += '0');
                        if (confirmPin.length == 4) {
                          if (pin == confirmPin) {
                            Navigator.pop(context, pin);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('PIN tidak cocok! Coba lagi.'),
                                backgroundColor: Color(0xFFEF4444),
                              ),
                            );
                            setDialogState(() {
                              pin = '';
                              confirmPin = '';
                              isConfirming = false;
                            });
                          }
                        }
                      }
                    } else {
                      if (pin.length < 4) {
                        setDialogState(() => pin += '0');
                        if (pin.length == 4) {
                          setDialogState(() => isConfirming = true);
                        }
                      }
                    }
                  }),
                  _buildNumberButton('⌫', () {
                    if (isConfirming) {
                      if (confirmPin.isNotEmpty) {
                        setDialogState(() => confirmPin = confirmPin.substring(0, confirmPin.length - 1));
                      }
                    } else {
                      if (pin.isNotEmpty) {
                        setDialogState(() => pin = pin.substring(0, pin.length - 1));
                      }
                    }
                  }),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: const Color(0xFFA1A1A6))),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _showPinVerifyDialog(String correctPin) async {
    String enteredPin = '';

    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1C1C1E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Verifikasi PIN', style: TextStyle(color: const Color(0xFFFFFFFF))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Masukkan PIN kamu',
                style: TextStyle(color: const Color(0xFFA1A1A6)),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  4,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: enteredPin.length > index
                          ? const Color(0xFFAFCBEE)
                          : const Color(0xFF38383A),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  ...List.generate(9, (i) => i + 1).map(
                    (num) => _buildNumberButton(
                      num.toString(),
                      () {
                        if (enteredPin.length < 4) {
                          setDialogState(() => enteredPin += num.toString());
                          if (enteredPin.length == 4) {
                            if (enteredPin == correctPin) {
                              Navigator.pop(context, true);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('PIN salah!'),
                                  backgroundColor: Color(0xFFEF4444),
                                ),
                              );
                              setDialogState(() => enteredPin = '');
                            }
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(),
                  _buildNumberButton('0', () {
                    if (enteredPin.length < 4) {
                      setDialogState(() => enteredPin += '0');
                      if (enteredPin.length == 4) {
                        if (enteredPin == correctPin) {
                          Navigator.pop(context, true);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('PIN salah!'),
                              backgroundColor: Color(0xFFEF4444),
                            ),
                          );
                          setDialogState(() => enteredPin = '');
                        }
                      }
                    }
                  }),
                  _buildNumberButton('⌫', () {
                    if (enteredPin.isNotEmpty) {
                      setDialogState(() => enteredPin = enteredPin.substring(0, enteredPin.length - 1));
                    }
                  }),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal', style: TextStyle(color: const Color(0xFFA1A1A6))),
            ),
          ],
        ),
      ),
    ) ?? false;
  }

  Widget _buildNumberButton(String number, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            number,
            style: const TextStyle(
              color: const Color(0xFFFFFFFF),
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
