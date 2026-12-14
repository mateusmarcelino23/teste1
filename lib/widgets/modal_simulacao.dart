import 'package:flutter/material.dart'; // importando material do flutter
import 'package:fl_chart/fl_chart.dart'; // importando Fl Chart para os gráficos
import 'package:intl/intl.dart';

class modalResultado extends StatelessWidget { // criando classe statelesswidget, que indica que não será dinâmica, para o resultado do modal
  final Map<String, dynamic> indicadores; // os indicadores que o json vai mandar são guardados e organizados aqui
  final List<dynamic> grafico; // as informações do gráfico do json será guardada aqui

  const modalResultado({
    super.key,
    required this.indicadores,
    required this.grafico
  }); // construtor de classe que dá permissão às informações para formar o modal

  @override
  Widget build(BuildContext context) {
    // extrai os valores do Map dos indicadores
    // converte com segurança para número decimal e com 0.0 caso venha nulo ou inválido
    final double lucro =
        double.tryParse(indicadores['lucro_liquido'].toString()) ?? 0.0;
    final double margem =
        double.tryParse(indicadores['margem_lucro'].toString()) ?? 0.0;
    final double pontoEquilibrio =
        double.tryParse(indicadores['ponto_equilibrio'].toString()) ?? 0.0;

    // extrai os valores da lista do gráfico (cada unidade para um mês)
    final List<FlSpot> faturamentoAcumulado = [];
    final List<FlSpot> lucroAcumulado = [];

    for (int i = 0; i < grafico.length; i++) { // percorre cada mês da lista "grafico" para preencher os pontos (X, Y) do gráfico
      final item = grafico[i] as Map<String, dynamic>; // pega os dados do mês atual e avisa pro flutter que eles são um Map
      // coloca os valores do plano cartesiano em decimal com segurança
      final double fat =
          double.tryParse(item['faturamento_acumulado'].toString()) ?? 0.0;
      final double luc =
          double.tryParse(item['lucro_acumulado'].toString()) ?? 0.0;

      faturamentoAcumulado.add(FlSpot(i.toDouble(), fat)); // eixo X do gráfico para cada mês
      lucroAcumulado.add(FlSpot(i.toDouble(), luc)); // eixo Y do gráfico para lucro acumulado
    }

    final formatadorMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    // define a largura dos gráficos
    final double intervaloMeses = grafico.length <= 12
        ? 1 // para 12 meses, mostra 1 por 1
        : (grafico.length / 6).ceilToDouble(); // ao passar de 12 meses, os pontos são divididos para 6

        return AlertDialog(
          // conteúdo do modal
          title: const Text(
            'Resultado do Cenário',
          ), // título que aparece na parte de cima do modal
          content: Column( // os elementos vão ficar um abaixo do outro
            mainAxisSize: MainAxisSize.min, // coloca um espaçamento mínimo do elemento para a borda do modal
            crossAxisAlignment: CrossAxisAlignment.start, // posiciona todos os elementos ao lado esquerdo
            children: [
              Text('Lucro Líquido: R\$ ${formatadorMoeda.format(lucro)}'), // mostra o resultado com o formato decimal correto 
              const SizedBox(height: 8),
              Text('Margem de Lucro: ${margem.toStringAsFixed(2)}%'),
              const SizedBox(height: 8),
              Text(
                'Ponto de Equilíbrio: R\$ ${formatadorMoeda.format(pontoEquilibrio)}',
              ),
              const SizedBox(height: 16),
              const Text( // início do gráfico
                'Evolução Acumulada',
                style: TextStyle(fontWeight: FontWeight.bold),
              ), // texto acima do gráfico
              const SizedBox(height: 6),
              const Row( // elementos na horizontal
                children: [
                  Icon(Icons.show_chart, size: 16, color: Colors.blue), // ícone do gráfico
                  SizedBox(width: 4),
                  Text('Faturamento', style: TextStyle(fontSize: 12)), // texto ao lado do ícone
                ],
              ),
              const SizedBox(height: 8),
              if (grafico.isEmpty)
                const Text('Sem dados de progressão para exibir') // se o gráfico estiver vazio, exibe essa mensagem
              else // se houver informações no gráfico, ele aparece
                SizedBox(
                  width: double.maxFinite, // largura do gráfico é o máximo que o modal suporta
                  height: 220, // altura do gráfico definida
                  child: LineChart( // criação das informações do gráfico com FL Chart
                    LineChartData( // formato dos dados
                      gridData: const FlGridData(show: false), // mostrar grid do gráfico desativado
                      borderData: FlBorderData(show: true), // mostrar bordas do gráfico ativado
                      titlesData: FlTitlesData( // títulos ao redor do gráfico
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ), // nenhuma informação acima do gráfico
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ), // nenhuma informação à direita do gráfico
                        bottomTitles: AxisTitles( // títulos abaixo do gráfico
                          sideTitles: SideTitles(
                            showTitles: true, // permite informações abaixo do gráfico
                            reservedSize: 28, // espaço abaixo do gráfico
                            interval: intervaloMeses, // intervalo das informações de acordo com a largura definida no início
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
                        leftTitles: AxisTitles( // títulos à esquerda do gráfico
                          sideTitles: SideTitles(
                            showTitles: true, // permite informações do lado esquerdo do gráfico
                            reservedSize: 30, // espaço à esquerda do gráfico
                            getTitlesWidget: (value, meta) {
                              final String label = value.abs() >= 1000
                                  ? '${(value / 1000).toStringAsFixed(0)}k'
                                  : value.toStringAsFixed(0);
                              return SideTitleWidget(
                                meta: meta,
                                space: 3,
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
                          dotData: FlDotData(show: grafico.length <= 12),
                        ),
                        LineChartBarData(
                          spots: lucroAcumulado,
                          isCurved: false,
                          color: Colors.green,
                          barWidth: 2.5,
                          dotData: FlDotData(show: grafico.length <= 12),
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
    }
  }
