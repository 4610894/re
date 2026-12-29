                <!-- ============================================ -->
                <!-- CONTAINER ÁREA: HOME (Volumetria Consolidada)-->
                <!-- ============================================ -->
                <div id="area-home" class="area-content active">

                    <!-- Toolbar de Volumetria e Exportação -->
                    <div class="home-toolbar">
                        <div class="home-toolbar-left">
                            <span style="font-size: 11px; color: var(--text-secondary); font-weight: 700; text-transform: uppercase;">Período da Volumetria:</span>
                            <select id="homeMesRef" class="home-select-mes" onchange="atualizarHomeVolumetria()">
                                <option value="GLOBAL">Período Base (Filtros do Topo)</option>
                            </select>
                            <label class="rv-chk-label" style="margin-left: 6px;">
                                <input type="checkbox" id="homeIncluirCanceladas" checked onchange="atualizarHomeVolumetria()">
                                Incluir canceladas
                            </label>
                        </div>
                        <div class="home-toolbar-right">
                            <span id="homePeriodoInfo" style="font-size: 11px; color: var(--text-secondary);"></span>
                            <button class="btn-excel" onclick="exportarExcelVolumetriaHome()">
                                <span>📊</span> Exportar Excel (.xlsx)
                            </button>
                        </div>
                    </div>

                    <!-- KPIs Consolidados (Todas as Áreas) -->
                    <div class="kpi-grid-4-cols">
                        <div class="kpi-card status-green">
                            <span class="kpi-title">Volume Global Processado</span>
                            <span class="kpi-value" id="kpiHomeVol">0</span>
                            <span class="kpi-sub" id="kpiHomeVolSub">Operações consolidadas</span>
                        </div>
                        <div class="kpi-card status-green">
                            <span class="kpi-title">Financeiro Global Movimentado</span>
                            <span class="kpi-value" id="kpiHomeFin">R$ 0,00</span>
                            <span class="kpi-sub" id="kpiHomeFinSub">Acumulado no período</span>
                        </div>
                        <div class="kpi-card">
                            <span class="kpi-title">Média Diária Consolidada</span>
                            <span class="kpi-value" style="color: var(--accent-cyan);" id="kpiHomeMediaDia">0</span>
                            <span class="kpi-sub" id="kpiHomeDiasSub">0 dias úteis • 0 áreas com dados</span>
                        </div>
                        <div class="kpi-card">
                            <span class="kpi-title">Saúde do SLA (SELIC)</span>
                            <span class="kpi-value" id="kpiHomeSLA">0%</span>
                            <span class="kpi-sub alert">Aderência ≤ 60 min</span>
                        </div>
                    </div>

                    <!-- Gráficos Gerais de Volumetria -->
                    <div class="rv-grid-2">
                        <div class="chart-container" style="height: 330px; margin-bottom: 0;">
                            <div class="title">
                                <div>
                                    <h3>Evolução Diária de Volumetria por Área</h3>
                                    <small id="subHomeEvolucao" class="sub">Comparativo diário consolidado</small>
                                </div>
                                <div class="evol-toggle" id="toggleHomeMetric">
                                    <button class="active" onclick="setHomeChartMetric('qtd', this)">Quantidade</button>
                                    <button onclick="setHomeChartMetric('fin', this)">Financeiro</button>
                                </div>
                            </div>
                            <div style="position: relative; flex: 1; min-height: 0; width: 100%;">
                                <canvas id="chartHomeEvolucao"></canvas>
                            </div>
                        </div>

                        <div class="chart-container" style="height: 330px; margin-bottom: 0;">
                            <div class="title">
                                <div>
                                    <h3>Participação por Área</h3>
                                    <small id="subHomeDist" class="sub">Total acumulado no período</small>
                                </div>
                                <span class="tag">CROSS-AREA</span>
                            </div>
                            <div style="position: relative; flex: 1; min-height: 0; width: 100%;">
                                <canvas id="chartHomeDistribuicao"></canvas>
                            </div>
                        </div>
                    </div>

                    <!-- Resumo Consolidado por Área -->
                    <div class="table-container" style="margin-bottom: 18px;">
                        <div class="rv-table-toolbar">
                            <div class="title" style="margin-bottom: 0;">
                                <h3>Resumo Consolidado por Área</h3>
                            </div>
                            <span class="tag">CLIQUE NA ÁREA PARA DETALHAR</span>
                        </div>
                        <div class="tablewrap">
                            <table>
                                <thead>
                                    <tr>
                                        <th>Área</th>
                                        <th>Status Base</th>
                                        <th style="text-align:right;">Dias Úteis</th>
                                        <th style="text-align:right;">Quantidade Total</th>
                                        <th style="text-align:right;">Média / Dia</th>
                                        <th style="text-align:right;">Financeiro Total</th>
                                        <th style="text-align:right;">Ticket Médio</th>
                                        <th style="text-align:right;">% Share (Qtd)</th>
                                    </tr>
                                </thead>
                                <tbody id="homeResumoTbody"></tbody>
                            </table>
                        </div>
                    </div>

                    <!-- Matriz Diária Lado a Lado (Espelho da Planilha Excel) -->
                    <div class="table-container">
                        <div class="rv-table-toolbar">
                            <div class="title" style="margin-bottom: 0;">
                                <h3>Volumetria Diária por Área (Modelo Planilha Executiva)</h3>
                            </div>
                            <span class="tag">DATA × QUANTIDADE × FINANCEIRO</span>
                        </div>
                        <div id="homeMatrizWrap" class="home-matrix-wrap"></div>
                    </div>

                </div>
