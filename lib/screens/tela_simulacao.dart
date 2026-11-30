import 'package:flutter/material.dart'; // importa o pacote para usar os widgets do Flutter
import 'dart:convert'; // para converter dados entre json e objetos no dart
import 'package:http/http.dart' as http; // para fazer requisições http
import 'package:fl_chart/fl_chart.dart';

class TelaSimulacao extends StatefulWidget {
  // inicia a class com o tipo de widget dinâmico porque a página precisa guardar informações
  const TelaSimulacao({super.key}); // construtor da classe

  @override
  State<TelaSimulacao> createState() => _SimulacaoState(); // criando state para fazer a próxima classe (statefulwdget precisa de duas classes)
}

class _SimulacaoState extends State<TelaSimulacao> {
  // classe essencial especialmente para statefulwidget onde será construída a tela

  String?
  regimeSelecionado; // variável criada para atualizar regime tributário escolhido pelo usuário

  final _faturamentoController =
      TextEditingController(); // variável para criar o valor do campo de faturamento
  final _custosvariaveisController =
      TextEditingController(); // variável para criar o valor do campo de custos variáveis
  final _custosfixosController =
      TextEditingController(); // variável para criar o valor do campo de custos fixos
  final _projecaoController =
      TextEditingController(); // variável para criar o valor do campo de projeção de meses

  String resultadoCard = ""; // variável para guardar resposta vindo do php
  bool _isLoading =
      false; // variável para o carregamento dos dados antes da resposta

  Future<void> enviarDadosPHP() async {
    // função criada para enviar os dados preenchidos pelo usuário em cada campo do formulário para a api
    final url = Uri.parse(
      'http://localhost:8000/backend/simular.php',
    ); // pega a url da api

    setState(() {
      _isLoading = true;
    }); // atualiza a interface para mostrar o loading na tela

    try {
      // inicia bloco try-catch para capturar possíveis falhas na internet ou erros inesperados
      final resposta = await http.post(
        // envia a requisição http do tipo post para o servidor e aguarda a resposta
        url,
        headers: {
          "Content-Type": "application/json",
        }, // os dados enviados serão em formato json
        body: jsonEncode({
          // dados enviados em formato de controller convertidos para o formato da api
          "faturamento": _faturamentoController.text,
          "regime": regimeSelecionado,
          "custos_variaveis": _custosvariaveisController.text,
          "custos_fixos": _custosfixosController.text,
          "projecao_meses": _projecaoController.text,
        }),
      );

      if (!mounted) return;

      if (resposta.statusCode == 200) {
        // se a resposta for bem sucedida
        final dadosResposta = jsonDecode(
          resposta.body,
        ); // o json retorna os resultados da api
        final indicadores =
            dadosResposta['indicadores'] as Map<String, dynamic>;
        final grafico = (dadosResposta['grafico'] as List<dynamic>?) ?? [];
        _exibirResultado(indicadores, grafico);
      } else {
        debugPrint(
          "Erro no servidor: ${resposta.statusCode}",
        ); // se a resposta tiver falhado, o card mostrará o erro no servidor
      }
    } catch (e) {
      // caso ocorra falha de rede, falta de internet ou erro na conversão de dados do JSON, exibe a mensagem de erro na tela
      debugPrint("Falha na conexão: $e");
    } finally {
      // Garante que o indicador de carregamento seja desativado ao final do processo, dando certo ou errado
      if (mounted)
        setState(() {
          _isLoading = false;
        });
    }
  }

  void _exibirResultado(
    Map<String, dynamic> indicadores,
    List<dynamic> grafico,
  ) {
    final double lucro =
        double.tryParse(indicadores['lucro_liquido'].toString()) ?? 0.0;
    final double margem =
        double.tryParse(indicadores['margem_lucro'].toString()) ?? 0.0;
    final double pontoEquilibrio =
        double.tryParse(indicadores['ponto_equilibrio'].toString()) ?? 0.0;

    final List<FlSpot> faturamentoAcumulado = [];
    final List<FlSpot> lucroAcumulado = [];

    for (int i = 0; i < grafico.length; i++) {
      final item = grafico[i] as Map<String, dynamic>;
      final double fat =
          double.tryParse(item['faturamento_acumulado'].toString()) ?? 0.0;
      final double luc =
          double.tryParse(item['lucro_acumulado'].toString()) ?? 0.0;

      faturamentoAcumulado.add(FlSpot(i.toDouble(), fat));
      lucroAcumulado.add(FlSpot(i.toDouble(), luc));
    }

    final double intervaloMeses = grafico.length <= 12
        ? 1
        : (grafico.length / 6).ceilToDouble();

    showDialog(
      // modal que será exibido assim que a resposta for enviada com os resultados
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          // conteúdo do modal
          title: const Text(
            'Resultado do Cenário',
          ), // título que aparece na parte de cima do modal
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lucro Líquido: R\$ ${lucro.toStringAsFixed(2)}'),
              const SizedBox(height: 8),
              Text('Margem de Lucro: ${margem.toStringAsFixed(2)}%'),
              const SizedBox(height: 8),
              Text(
                'Ponto de Equilíbrio: R\$ ${pontoEquilibrio.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 16),
              const Text(
                'Evolução Acumulada',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Row(
                children: [
                  Icon(Icons.show_chart, size: 16, color: Colors.blue),
                  SizedBox(width: 4),
                  Text('Faturamento', style: TextStyle(fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              if (grafico.isEmpty)
                const Text('Sem dados de progressão para exibir')
              else
                SizedBox(
                  width: double.maxFinite,
                  height: 220,
                  child: LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: true),
                      borderData: FlBorderData(show: true),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: intervaloMeses,
                            getTitlesWidget: (value, meta) {
                              final int index = value.round();
                              if (index < 0 || index >= grafico.length) {
                                return const SizedBox.shrink();
                              }
                              if ((value - index).abs() > 0.01) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                space: 6,
                                child: Text(
                                  'M${index + 1}',
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final String label = value.abs() >= 1000
                                  ? '${(value / 1000).toStringAsFixed(0)}k'
                                  : value.toStringAsFixed(0);
                              return SideTitleWidget(
                                meta: meta,
                                space: 6,
                                child: Text(
                                  label,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: faturamentoAcumulado,
                          isCurved: false,
                          color: Colors.blue,
                          barWidth: 2.5,
                          dotData: FlDotData(show: grafico.length <= 12)
                        ),
                        LineChartBarData(
                          spots: lucroAcumulado,
                          isCurved: false,
                          color: Colors.green,
                          barWidth: 2.5,
                          dotData: FlDotData(show: grafico.length <= 12)
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            // funções e aparência
            TextButton(
              onPressed: (() => Navigator.of(context).pop()),
              child: const Text('Fechar'),
            ), // botão para fechar o modal
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _faturamentoController.dispose();
    _custosvariaveisController.dispose();
    _custosfixosController.dispose();
    _projecaoController.dispose();

    super.dispose();
  } // garante que as variáveis não pesem desnecessariamente na memória RAM

  @override
  Widget build(BuildContext context) {
    // construindo widget
    return Scaffold(
      // estrutura básica da página
      backgroundColor: const Color(0xFF212127), // cor de fundo

      appBar: AppBar(
        title: const Text('Fazer Simulação'),
      ), // título na barra superior

      body: Center(
        // todos os elementos ficarão no centro da tela
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),

            child: Column(
              // conteúdo do container é uma coluna
              children: [
                // todos os elementos da coluna
                TextField(
                  // campo de texto
                  controller:
                      _faturamentoController, // transforma a variável do início em um valor para criar o cálculo na saída
                  style: const TextStyle(
                    color: Colors.white,
                  ), //estilos do texto que é digitado pelo usuário
                  decoration: const InputDecoration(
                    // colocar decoração
                    labelText: 'Faturamento Bruto (Em R\$)',
                    labelStyle: TextStyle(color: Colors.white),
                  ), // texto apresentado e estilo do texto
                ),

                const SizedBox(
                  height: 50,
                ), // distância entre um campo e outro no formulário

                DropdownButtonFormField(
                  // campo de seleção
                  style: TextStyle(
                    color: Colors.white,
                  ), // estilo da opção selecionado pelo usuário no campo
                  decoration: InputDecoration(
                    // colocar decoração
                    labelText: 'Regime Tributário',
                    labelStyle: TextStyle(color: Colors.white),
                  ), //estilo das opções que aparecem para selecionar

                  selectedItemBuilder: (BuildContext context) {
                    // estilo do item no formulário quando ele for selecionado
                    return [
                      'Simples Nacional',
                      'Lucro Presumido',
                      'Lucro Real',
                    ].map((String texto) {
                      // percorre as opções disponíveis, a string recebe cada item e "texto" é o nome dado ao item atual
                      return Text(
                        // cria o texto de cada opção
                        texto, // transforma cada nome em um widget de texto
                        style: const TextStyle(
                          color: Colors.white,
                        ), // estilo do texto
                      );
                    }).toList(); // converte o resultado em uma lista
                  },

                  items: [
                    DropdownMenuItem(
                      value: 'simples',
                      child: const Text(
                        'Simples Nacional',
                        style: TextStyle(color: Colors.black),
                      ),
                    ),

                    DropdownMenuItem(
                      value: 'presumido',
                      child: const Text(
                        'Lucro Presumido',
                        style: TextStyle(color: Colors.black),
                      ),
                    ),

                    DropdownMenuItem(
                      value: 'real',
                      child: const Text(
                        'Lucro Real',
                        style: TextStyle(color: Colors.black),
                      ),
                    ),
                  ], // opções com seus valores e a forma escrita que o usuário vê

                  onChanged: (novoValor) {
                    // a partir do momento que o usuário clicar em uma nova opção, ela vai ser escolhida como novo valor
                    setState(() {
                      // atualização do campo
                      regimeSelecionado =
                          novoValor; // variável do regime tributário se torna o novo valor selecionado
                    });
                  },
                ),

                const SizedBox(height: 50),

                TextField(
                  controller: _custosvariaveisController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Custos Variáveis (Em R\$)',
                    labelStyle: TextStyle(color: Colors.white),
                  ),
                ),

                const SizedBox(height: 50),

                TextField(
                  controller: _custosfixosController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Custos Fixos Mensais (Em R\$)',
                    labelStyle: TextStyle(color: Colors.white),
                  ),
                ),

                const SizedBox(height: 50),

                TextField(
                  controller: _projecaoController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Projeção de Meses (1-60)',
                    labelStyle: TextStyle(color: Colors.white),
                  ),
                ),

                const SizedBox(height: 70),

                ElevatedButton(
                  // botão de fazer a simulação
                  onPressed: _isLoading
                      ? null
                      : enviarDadosPHP, // ao pressionar o botão, o sistema envia os dados e espera a resposta do json

                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Fazer Simulação'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
