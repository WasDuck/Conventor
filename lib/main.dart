import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(CurrencyConverterApp());
}

class CurrencyConverterApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Конвертер валют',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: CurrencyConverterScreen(),
    );
  }
}

class CurrencyConverterScreen extends StatefulWidget {
  @override
  _CurrencyConverterScreenState createState() => _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState extends State<CurrencyConverterScreen> {
  final TextEditingController _amountController = TextEditingController();
  double _convertedAmount = 0.0;
  bool _isLoading = false;
  String _errorMessage = '';

  String _fromCurrency = 'USD';
  String _toCurrency = 'EUR';

  final List<String> _currencies = [
    'USD', 'EUR', 'RUB', 'GBP', 'JPY', 'CNY', 'CAD', 'AUD', 'CHF', 'TRY'
  ];

  Map<String, double> _exchangeRates = {};

  @override
  void initState() {
    super.initState();
    _loadExchangeRates();
    _amountController.text = '1.0';
  }

  Future<void> _loadExchangeRates() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final response = await http.get(
        Uri.parse('https://api.freecurrencyapi.com/v1/latest?apikey=fca_live_0fRAmQ9qGJYHp7JvXqQ8hK8t8zZzZzZzZzZzZz&base_currency=USD'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _exchangeRates = Map<String, double>.from(data['data']);
          _exchangeRates['USD'] = 1.0;
        });
        _convertCurrency();
      } else {
        throw Exception('Ошибка загрузки: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Ошибка загрузки курсов. Проверьте интернет соединение.';
        _setFallbackRates();
        _convertCurrency();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _setFallbackRates() {
    _exchangeRates = {
      'USD': 1.0,
      'EUR': 0.92,
      'RUB': 92.5,
      'GBP': 0.79,
      'JPY': 148.0,
      'CNY': 7.18,
      'CAD': 1.35,
      'AUD': 1.52,
      'CHF': 0.88,
      'TRY': 28.5,
    };
  }

  void _convertCurrency() {
    if (_amountController.text.isEmpty || _exchangeRates.isEmpty) {
      setState(() {
        _convertedAmount = 0.0;
      });
      return;
    }

    try {
      final amount = double.parse(_amountController.text);

      final amountInUSD = amount / _exchangeRates[_fromCurrency]!;
      final converted = amountInUSD * _exchangeRates[_toCurrency]!;

      setState(() {
        _convertedAmount = converted;
        _errorMessage = '';
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Ошибка конвертации. Проверьте введенные данные.';
      });
    }
  }

  void _swapCurrencies() {
    setState(() {
      final temp = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = temp;
      _convertCurrency();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Конвертер валют'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadExchangeRates,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Поле ввода суммы
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    TextField(
                      controller: _amountController,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Сумма',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      onChanged: (value) => _convertCurrency(),
                    ),
                    SizedBox(height: 16),
                    // Выбор валют
                    Row(
                      children: [
                        Expanded(
                          child: _buildCurrencyDropdown(_fromCurrency, (value) {
                            setState(() {
                              _fromCurrency = value!;
                              _convertCurrency();
                            });
                          }, 'Из'),
                        ),
                        IconButton(
                          icon: Icon(Icons.swap_horiz),
                          onPressed: _swapCurrencies,
                          color: Colors.blue,
                        ),
                        Expanded(
                          child: _buildCurrencyDropdown(_toCurrency, (value) {
                            setState(() {
                              _toCurrency = value!;
                              _convertCurrency();
                            });
                          }, 'В'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 24),

            // Результат конвертации
            Card(
              elevation: 4,
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Text(
                      'Результат:',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '${_convertedAmount.toStringAsFixed(2)} $_toCurrency',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[700],
                      ),
                    ),
                    SizedBox(height: 8),
                    if (_exchangeRates.isNotEmpty)
                      Text(
                        '1 $_fromCurrency = ${(_exchangeRates[_toCurrency]! / _exchangeRates[_fromCurrency]!).toStringAsFixed(4)} $_toCurrency',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 16),

            // Индикатор загрузки или сообщение об ошибке
            if (_isLoading)
              Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 8),
                  Text('Загрузка курсов...'),
                ],
              )
            else if (_errorMessage.isNotEmpty)
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.orange),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage,
                        style: TextStyle(color: Colors.orange[800]),
                      ),
                    ),
                  ],
                ),
              ),

            Spacer(),

            Text(
              'Курсы обновляются в реальном времени',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencyDropdown(String value, ValueChanged<String?> onChanged, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 4),
        DropdownButtonFormField<String>(
          value: value, //
          onChanged: onChanged,
          items: _currencies.map((currency) {
            return DropdownMenuItem<String>(
              value: currency,
              child: Text(currency),
            );
          }).toList(),
          decoration: InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }
}