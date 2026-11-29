import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String enteredPin = '';
  String correctPin = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPin();
  }

  Future<void> _loadPin() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      correctPin = prefs.getString('user_pin') ?? '';
      isLoading = false;
    });
  }

  void _onNumberTap(String number) {
    if (enteredPin.length < 4) {
      setState(() {
        enteredPin += number;
      });
      
      if (enteredPin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _onBackspace() {
    if (enteredPin.isNotEmpty) {
      setState(() {
        enteredPin = enteredPin.substring(0, enteredPin.length - 1);
      });
    }
  }

  Future<void> _verifyPin() async {
    await Future.delayed(const Duration(milliseconds: 100));
    
    if (enteredPin == correctPin) {
      // PIN correct - unlock app
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } else {
      // PIN wrong - shake and clear
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ PIN salah! Coba lagi.'),
            backgroundColor: Color(0xFFEF4444),
            duration: Duration(seconds: 1),
          ),
        );
      }
      
      setState(() {
        enteredPin = '';
      });
    }
  }

  Future<void> _forgotPin() async {
    final prefs = await SharedPreferences.getInstance();
    final securityQuestion = prefs.getString('security_question');
    final securityAnswer = prefs.getString('security_answer');

    if (securityQuestion == null || securityAnswer == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pertanyaan keamanan belum diatur. Hubungi admin atau reinstall aplikasi.'),
            backgroundColor: Color(0xFFEF4444),
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    // Show security question dialog
    final userAnswer = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final answerController = TextEditingController();
        return AlertDialog(
          backgroundColor: const Color(0xFF212121),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text(
            'Pertanyaan Keamanan',
            style: TextStyle(color: const Color(0xFFFFFFFF)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                securityQuestion,
                style: const TextStyle(
                  color: Color(0xFFAFCBEE),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: answerController,
                decoration: const InputDecoration(
                  hintText: 'Masukkan jawaban',
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: const Color(0xFFB9B9B9))),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, answerController.text),
              child: const Text('Verifikasi', style: TextStyle(color: Color(0xFFAFCBEE))),
            ),
          ],
        );
      },
    );

    if (userAnswer != null && userAnswer.toLowerCase() == securityAnswer.toLowerCase()) {
      // Answer correct - allow to reset PIN
      if (mounted) {
        final newPin = await _showResetPinDialog();
        if (newPin != null) {
          await prefs.setString('user_pin', newPin);
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ PIN berhasil direset!'),
              backgroundColor: Color(0xFF19D600),
            ),
          );
          
          setState(() {
            correctPin = newPin;
            enteredPin = '';
          });
        }
      }
    } else if (userAnswer != null) {
      // Answer wrong
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Jawaban salah!'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<String?> _showResetPinDialog() async {
    String pin = '';
    String confirmPin = '';
    bool isConfirming = false;

    return await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF212121),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(
            isConfirming ? 'Konfirmasi PIN Baru' : 'PIN Baru',
            style: const TextStyle(color: const Color(0xFFFFFFFF)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isConfirming
                    ? 'Masukkan PIN lagi untuk konfirmasi'
                    : 'Masukkan 4 digit PIN baru',
                style: TextStyle(color: const Color(0xFFB9B9B9)),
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
                          : const Color(0xFF353535),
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
                    (num) => _buildDialogNumberButton(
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
                  _buildDialogNumberButton('0', () {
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
                  _buildDialogNumberButton('⌫', () {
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
              child: const Text('Batal', style: TextStyle(color: const Color(0xFFB9B9B9))),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0B0B0B),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFAFCBEE)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              
              // Lock Icon
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFAFCBEE).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock,
                  color: Color(0xFFAFCBEE),
                  size: 64,
                ),
              ),
              
              const SizedBox(height: 32),
              
              const Text(
                'MyUang Terkunci',
                style: TextStyle(
                  color: const Color(0xFFFFFFFF),
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 8),
              
              Text(
                'Masukkan PIN untuk membuka',
                style: TextStyle(
                  color: const Color(0xFFB9B9B9),
                  fontSize: 16,
                ),
              ),
              
              const SizedBox(height: 48),
              
              // PIN Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  4,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: enteredPin.length > index
                          ? const Color(0xFFAFCBEE)
                          : const Color(0xFF353535),
                      border: Border.all(
                        color: enteredPin.length > index
                            ? const Color(0xFFAFCBEE)
                            : const Color(0xFF797979),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Forgot PIN Button
              TextButton(
                onPressed: _forgotPin,
                child: const Text(
                  'Lupa PIN?',
                  style: TextStyle(
                    color: Color(0xFFAFCBEE),
                    fontSize: 16,
                  ),
                ),
              ),
              
              const Spacer(),
              
              // Number Pad
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.3,
                children: [
                  ...List.generate(9, (i) => i + 1).map(
                    (num) => _buildNumberButton(num.toString()),
                  ),
                  const SizedBox(), // Empty space
                  _buildNumberButton('0'),
                  _buildBackspaceButton(),
                ],
              ),
              
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumberButton(String number) {
    return GestureDetector(
      onTap: () => _onNumberTap(number),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF353535),
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            number,
            style: const TextStyle(
              color: const Color(0xFFFFFFFF),
              fontSize: 32,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackspaceButton() {
    return GestureDetector(
      onTap: _onBackspace,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF353535),
            width: 1,
          ),
        ),
        child: const Center(
          child: Icon(
            Icons.backspace_outlined,
            color: const Color(0xFFFFFFFF),
            size: 28,
          ),
        ),
      ),
    );
  }

  Widget _buildDialogNumberButton(String number, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF212121),
          borderRadius: BorderRadius.circular(12),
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
