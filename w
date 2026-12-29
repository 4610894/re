            // =========================================================================
            // HOME: VOLUMETRIA CONSOLIDADA MULTI-ÁREA + EXPORTAÇÃO EXCEL (.XLSX)
            // =========================================================================
            let homeChartMetric = 'qtd'; // 'qtd' | 'fin'
            let lastHomeSnapshot = null;

            const HOME_AREAS_CONFIG = [
                { key: 'selic',   label: 'Selic',     areaId: 'area-selic',   color: '#18e4ff', source: 'selic' },
                { key: 'rv',      label: 'RV',        areaId: 'area-rv',      color: '#22e3a1', source: 'boleta' },
                { key: 'futuros', label: 'Futuros',   areaId: 'area-futuros', color: '#ffd166', source: 'boleta' },
                { key: 'mrv',     label: 'Margem RV', areaId: 'area-mrv',     color: '#9b7bff', source: 'boleta' },
                { key: 'md',      label: 'Margem D',  areaId: 'area-md',      color: '#5383ff', source: 'boleta' },
                { key: 'termo',   label: 'Termo',     areaId: 'area-termo',   color: '#ff5c78', source: 'boleta' }
            ];

            function setHomeChartMetric(metric, btnEl) {
                homeChartMetric = metric;
                const grp = document.getElementById('toggleHomeMetric');
                if (grp) grp.querySelectorAll('button').forEach(b => b.classList.remove('active'));
                if (btnEl) btnEl.classList.add('active');
                atualizarHomeVolumetria();
            }

            function fmtDateBRFromYMD(ymd) {
                if (!ymd || ymd.length < 10) return ymd || '';
                return `${ymd.slice(8, 10)}/${ymd.slice(5, 7)}/${ymd.slice(0, 4)}`;
            }

            function popularSeletorMesesHome() {
                const select = document.getElementById('homeMesRef');
                if (!select) return;

                const mesesSet = new Set();
                rawData.forEach(d => { if (d.dateStr) mesesSet.add(d.dateStr.slice(0, 7)); });
                rawDataCanceladas.forEach(d => { if (d.dateStr) mesesSet.add(d.dateStr.slice(0, 7)); });
                Object.values(boletaStores).forEach(st => {
                    (st.data || []).forEach(d => { if (d.dateStr) mesesSet.add(d.dateStr.slice(0, 7)); });
                });

                const mesesOrdenados = [...mesesSet].sort().reverse();
                const valorAtual = select.value || 'GLOBAL';

                const mesesNomes = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];
                let html = '<option value="GLOBAL">Período Base (Filtros do Topo)</option>';
                mesesOrdenados.forEach(ym => {
                    const [ano, mes] = ym.split('-');
                    const nome = mesesNomes[parseInt(mes, 10) - 1] || mes;
                    html += `<option value="${ym}">${nome}/${ano} (${mes}/${ano})</option>`;
                });

                if (select.dataset.hash !== mesesOrdenados.join(',')) {
                    select.innerHTML = html;
                    select.dataset.hash = mesesOrdenados.join(',');
                    if ([...select.options].some(o => o.value === valorAtual)) {
                        select.value = valorAtual;
                    } else if (mesesOrdenados.length > 0) {
                        // Seleciona o mês mais recente automaticamente na primeira carga
                        select.value = mesesOrdenados[0];
                    }
                }
            }

            function coletarSnapshotVolumetriaHome() {
                popularSeletorMesesHome();

                const mesSel = document.getElementById('homeMesRef')?.value || 'GLOBAL';
                const incluirCanc = document.getElementById('homeIncluirCanceladas')?.checked ?? true;
                const startGlobal = document.getElementById('dataInicio1')?.value || '';
                const endGlobal = document.getElementById('dataFim1')?.value || '';
                const gestores1 = typeof getGestoresSelecionados === 'function' ? getGestoresSelecionados(1) : null;
                const origem1 = document.getElementById('filtroOrigem1')?.value || 'Todos';

                const passaPeriodo = (dateStr) => {
                    if (!dateStr) return false;
                    if (mesSel !== 'GLOBAL') return dateStr.slice(0, 7) === mesSel;
                    if (startGlobal && dateStr < startGlobal) return false;
                    if (endGlobal && dateStr > endGlobal) return false;
                    return true;
                };

                const areasResult = [];
                const allDatesSet = new Set();

                HOME_AREAS_CONFIG.forEach(cfg => {
                    let rows = [];
                    let statusTxt = 'Carregado';
                    let statusCls = 'rv-st-ok';

                    if (cfg.source === 'selic') {
                        const base = incluirCanc ? rawData.concat(rawDataCanceladas) : rawData;
                        rows = base
                            .filter(d =>
                                passaPeriodo(d.dateStr) &&
                                (gestores1 === null || gestores1.includes(d.gestor)) &&
                                (origem1 === 'Todos' || d.origem === origem1)
                            )
                            .map(d => ({ dateStr: d.dateStr, qtd: d.volume || 1, fin: Number(d.valor) || 0 }));
                        if (!rawData.length && !rawDataCanceladas.length) {
                            statusTxt = 'Sem base';
                            statusCls = 'rv-st-warn';
                        }
                    } else {
                        const st = boletaStores[cfg.key];
                        if (!st || !st.loaded) {
                            statusTxt = 'Carregando...';
                            statusCls = 'rv-st-info';
                        } else if (st.error) {
                            statusTxt = 'CSV ausente';
                            statusCls = 'rv-st-err';
                        } else {
                            rows = st.data
                                .filter(d => {
                                    if (!passaPeriodo(d.dateStr)) return false;
                                    if (!incluirCanc && isCanceladaRV(d.situacao_boleta)) return false;
                                    if (gestores1 !== null && !gestores1.includes(d.gestor)) return false;
                                    if (origem1 !== 'Todos' && !origem1.startsWith('Todas') && d.origem_boleta !== origem1) return false;
                                    return true;
                                })
                                .map(d => ({ dateStr: d.dateStr, qtd: 1, fin: Number(d.valor_operacao) || 0 }));
                        }
                    }

                    const byDate = {};
                    let totalQtd = 0;
                    let totalFin = 0;

                    rows.forEach(r => {
                        if (!byDate[r.dateStr]) byDate[r.dateStr] = { qtd: 0, fin: 0 };
                        byDate[r.dateStr].qtd += r.qtd;
                        byDate[r.dateStr].fin += r.fin;
                        totalQtd += r.qtd;
                        totalFin += r.fin;
                        allDatesSet.add(r.dateStr);
                    });

                    const daily = Object.keys(byDate).sort().map(dateStr => ({
                        dateStr,
                        dateBR: fmtDateBRFromYMD(dateStr),
                        qtd: byDate[dateStr].qtd,
                        fin: byDate[dateStr].fin
                    }));

                    areasResult.push({
                        ...cfg,
                        statusTxt,
                        statusCls,
                        daily,
                        byDate,
                        dias: daily.length,
                        totalQtd,
                        totalFin,
                        mediaDia: daily.length ? totalQtd / daily.length : 0,
                        ticket: totalQtd ? totalFin / totalQtd : 0
                    });
                });

                const allDates = [...allDatesSet].sort();
                const grandQtd = areasResult.reduce((s, a) => s + a.totalQtd, 0);
                const grandFin = areasResult.reduce((s, a) => s + a.totalFin, 0);
                const areasComDados = areasResult.filter(a => a.totalQtd > 0).length;

                // SLA SELIC no mesmo período selecionado da Home
                const selicAtivas = rawData.filter(d =>
                    passaPeriodo(d.dateStr) &&
                    (gestores1 === null || gestores1.includes(d.gestor)) &&
                    (origem1 === 'Todos' || d.origem === origem1)
                );
                const opsSLA = selicAtivas.filter(d => d.leadtime >= 0 && d.leadtime <= 60).length;
                const slaSelic = selicAtivas.length ? Math.round((opsSLA / selicAtivas.length) * 100) : 0;

                const periodoLabel = mesSel !== 'GLOBAL'
                    ? `Mês ${mesSel.slice(5, 7)}/${mesSel.slice(0, 4)}`
                    : (startGlobal && endGlobal ? `${fmtDateBRFromYMD(startGlobal)} a ${fmtDateBRFromYMD(endGlobal)}` : 'Período Base');

                return {
                    mesSel,
                    periodoLabel,
                    allDates,
                    areas: areasResult,
                    grandQtd,
                    grandFin,
                    areasComDados,
                    slaSelic
                };
            }

            function atualizarHomeVolumetria() {
                const snap = coletarSnapshotVolumetriaHome();
                lastHomeSnapshot = snap;

                // 1. KPIs Consolidados
                const numDias = snap.allDates.length;
                const mediaDiaGlobal = numDias ? Math.round(snap.grandQtd / numDias) : 0;

                safeSetElement('homePeriodoInfo', 'innerText', `${snap.periodoLabel} • ${numDias} dias úteis`);
                safeSetElement('kpiHomeVol', 'innerText', snap.grandQtd.toLocaleString('pt-BR'));
                safeSetElement('kpiHomeVolSub', 'innerText', `${snap.periodoLabel}`);
                safeSetElement('kpiHomeFin', 'innerText', formatBRLShort(snap.grandFin));
                safeSetElement('kpiHomeFinSub', 'innerText', `Ticket global: ${formatBRLShort(snap.grandQtd ? snap.grandFin / snap.grandQtd : 0)}`);
                safeSetElement('kpiHomeMediaDia', 'innerText', mediaDiaGlobal.toLocaleString('pt-BR'));
                safeSetElement('kpiHomeDiasSub', 'innerText', `${numDias} dias úteis • ${snap.areasComDados} áreas com dados`);
                safeSetElement('kpiHomeSLA', 'innerText', `${snap.slaSelic}%`);

                // 2. Tabela Resumo Consolidado por Área
                const tbodyResumo = document.getElementById('homeResumoTbody');
                if (tbodyResumo) {
                    tbodyResumo.innerHTML = snap.areas.map(a => {
                        const share = snap.grandQtd > 0 ? (a.totalQtd / snap.grandQtd) * 100 : 0;
                        return `
                            <tr style="cursor:pointer;" onclick="switchArea('${a.areaId}')" title="Abrir detalhamento de ${a.label}">
                                <td style="font-weight:700; color:#fff;">
                                    <span style="display:inline-block; width:8px; height:8px; border-radius:50%; background:${a.color}; margin-right:8px;"></span>${a.label}
                                </td>
                                <td><span class="rv-st-badge ${a.statusCls}">${a.statusTxt}</span></td>
                                <td style="text-align:right;">${a.dias}</td>
                                <td style="text-align:right; font-weight:700; color:var(--accent-cyan);">${a.totalQtd.toLocaleString('pt-BR')}</td>
                                <td style="text-align:right;">${Math.round(a.mediaDia).toLocaleString('pt-BR')}</td>
                                <td style="text-align:right; font-weight:600;">${formatBRLShort(a.totalFin)}</td>
                                <td style="text-align:right; color:#94a3b8;">${formatBRLShort(a.ticket)}</td>
                                <td style="text-align:right; font-weight:700;">${share.toFixed(1).replace('.', ',')}%</td>
                            </tr>
                        `;
                    }).join('') + `
                        <tr style="background: rgba(24,228,255,.08); font-weight:800;">
                            <td style="color:#fff;">TOTAL CONSOLIDADO</td>
                            <td>-</td>
                            <td style="text-align:right;">${numDias}</td>
                            <td style="text-align:right; color:var(--accent-cyan);">${snap.grandQtd.toLocaleString('pt-BR')}</td>
                            <td style="text-align:right;">${mediaDiaGlobal.toLocaleString('pt-BR')}</td>
                            <td style="text-align:right; color:var(--success-green);">${formatBRLShort(snap.grandFin)}</td>
                            <td style="text-align:right;">${formatBRLShort(snap.grandQtd ? snap.grandFin / snap.grandQtd : 0)}</td>
                            <td style="text-align:right;">100,0%</td>
                        </tr>
                    `;
                }

                // 3. Matriz Diária Lado a Lado (espelho visual da planilha Excel)
                renderHomeMatrizPlanilha(snap);

                // 4. Gráficos Consolidados
                renderHomeCharts(snap);
            }

            function renderHomeMatrizPlanilha(snap) {
                const wrap = document.getElementById('homeMatrizWrap');
                if (!wrap) return;

                const areasVisiveis = snap.areas.filter(a => a.daily.length > 0);
                if (!areasVisiveis.length) {
                    wrap.innerHTML = '<div class="rv-empty">Nenhum dado carregado para o período selecionado.</div>';
                    return;
                }

                const maxRows = Math.max(...areasVisiveis.map(a => a.daily.length));
                const fmtFinNum = (v) => new Intl.NumberFormat('pt-BR', { minimumFractionDigits: 2, maximumFractionDigits: 2 }).format(v || 0);

                // Cabeçalho 1: Nome de cada área (colspan=3)
                const headerAreas = areasVisiveis.map((a, idx) =>
                    `${idx > 0 ? '<th class="hm-sep"></th>' : ''}<th colspan="3" class="hm-area-group">${a.label}</th>`
                ).join('');

                // Cabeçalho 2: Data | Quantidade | Financeiro
                const headerCols = areasVisiveis.map((a, idx) =>
                    `${idx > 0 ? '<th class="hm-sep"></th>' : ''}<th class="hm-subhead">Data</th><th class="hm-subhead">Quantidade</th><th class="hm-subhead">Financeiro</th>`
                ).join('');

                // Linhas diárias
                let bodyRows = '';
                for (let r = 0; r < maxRows; r++) {
                    bodyRows += '<tr>' + areasVisiveis.map((a, idx) => {
                        const sep = idx > 0 ? '<td class="hm-sep"></td>' : '';
                        const item = a.daily[r];
                        if (!item) return `${sep}<td></td><td></td><td></td>`;
                        return `${sep}<td class="hm-date">${item.dateBR}</td><td>${item.qtd.toLocaleString('pt-BR')}</td><td>${fmtFinNum(item.fin)}</td>`;
                    }).join('') + '</tr>';
                }

                // Linha PARCIAL
                const parcialRow = '<tr class="hm-parcial">' + areasVisiveis.map((a, idx) => {
                    const sep = idx > 0 ? '<td class="hm-sep"></td>' : '';
                    return `${sep}<td style="text-align:center;">PARCIAL</td><td>${a.totalQtd.toLocaleString('pt-BR')}</td><td>${fmtFinNum(a.totalFin)}</td>`;
                }).join('') + '</tr>';

                // Linha TOTAL
                const totalRow = '<tr class="hm-total">' + areasVisiveis.map((a, idx) => {
                    const sep = idx > 0 ? '<td class="hm-sep"></td>' : '';
                    return `${sep}<td style="text-align:center;">TOTAL</td><td>${a.totalQtd.toLocaleString('pt-BR')}</td><td>${fmtFinNum(a.totalFin)}</td>`;
                }).join('') + '</tr>';

                wrap.innerHTML = `
                    <table class="home-matrix-table">
                        <thead>
                            <tr>${headerAreas}</tr>
                            <tr>${headerCols}</tr>
                        </thead>
                        <tbody>
                            ${bodyRows}
                            ${parcialRow}
                            ${totalRow}
                        </tbody>
                    </table>
                `;
            }

            function renderHomeCharts(snap) {
                const isFin = homeChartMetric === 'fin';
                const areasComDados = snap.areas.filter(a => a.totalQtd > 0);
                const labelsDias = snap.allDates.map(d => `${d.slice(8, 10)}/${d.slice(5, 7)}`);

                // Gráfico 1: Evolução Diária Empilhada por Área
                const ctxEvol = document.getElementById('chartHomeEvolucao');
                if (ctxEvol) {
                    const datasets = areasComDados.map(a => ({
                        label: a.label,
                        data: snap.allDates.map(dt => {
                            const cell = a.byDate[dt];
                            return cell ? (isFin ? cell.fin : cell.qtd) : 0;
                        }),
                        backgroundColor: a.color + 'cc',
                        borderColor: a.color,
                        borderWidth: 1,
                        borderRadius: 4
                    }));

                    if (charts.homeEvolucao) charts.homeEvolucao.destroy();
                    charts.homeEvolucao = new Chart(ctxEvol.getContext('2d'), {
                        type: 'bar',
                        data: { labels: labelsDias, datasets },
                        options: {
                            responsive: true,
                            maintainAspectRatio: false,
                            interaction: { mode: 'index', intersect: false },
                            animation: { duration: 450 },
                            plugins: {
                                legend: { position: 'top', labels: { color: '#cbd5e1', usePointStyle: true, boxWidth: 8, font: { size: 10.5 } } },
                                tooltip: {
                                    callbacks: {
                                        label: (ctx) => `${ctx.dataset.label}: ${isFin ? formatBRLShort(ctx.parsed.y) : Math.round(ctx.parsed.y).toLocaleString('pt-BR') + ' ops'}`
                                    }
                                }
                            },
                            scales: {
                                x: { stacked: true, grid: { color: 'rgba(255,255,255,.04)' }, ticks: { color: '#94a3b8' } },
                                y: {
                                    stacked: true,
                                    beginAtZero: true,
                                    grid: { color: 'rgba(255,255,255,.05)' },
                                    ticks: {
                                        color: '#94a3b8',
                                        callback: (v) => isFin ? formatBRLShort(v) : Number(v).toLocaleString('pt-BR')
                                    }
                                }
                            }
                        }
                    });
                }

                // Gráfico 2: Comparativo Total por Área
                const ctxDist = document.getElementById('chartHomeDistribuicao');
                if (ctxDist) {
                    const ordered = [...areasComDados].sort((a, b) => (isFin ? b.totalFin - a.totalFin : b.totalQtd - a.totalQtd));
                    if (charts.homeDistribuicao) charts.homeDistribuicao.destroy();
                    charts.homeDistribuicao = new Chart(ctxDist.getContext('2d'), {
                        type: 'bar',
                        data: {
                            labels: ordered.map(a => a.label),
                            datasets: [{
                                label: isFin ? 'Financeiro Total' : 'Quantidade Total',
                                data: ordered.map(a => isFin ? a.totalFin : a.totalQtd),
                                backgroundColor: ordered.map(a => a.color + 'cc'),
                                borderColor: ordered.map(a => a.color),
                                borderWidth: 1,
                                borderRadius: 7
                            }]
                        },
                        options: {
                            indexAxis: 'y',
                            responsive: true,
                            maintainAspectRatio: false,
                            animation: { duration: 450 },
                            plugins: {
                                legend: { display: false },
                                tooltip: {
                                    callbacks: {
                                        label: (ctx) => isFin ? formatBRLShort(ctx.parsed.x) : `${Math.round(ctx.parsed.x).toLocaleString('pt-BR')} operações`
                                    }
                                }
                            },
                            scales: {
                                x: {
                                    beginAtZero: true,
                                    grid: { color: 'rgba(255,255,255,.05)' },
                                    ticks: { color: '#94a3b8', callback: (v) => isFin ? formatBRLShort(v) : Number(v).toLocaleString('pt-BR') }
                                },
                                y: { grid: { display: false }, ticks: { color: '#e2e8f0', font: { weight: '600' } } }
                            }
                        }
                    });
                }
            }

            function excelColLetter(n) {
                let s = '';
                while (n > 0) {
                    const m = (n - 1) % 26;
                    s = String.fromCharCode(65 + m) + s;
                    n = Math.floor((n - 1) / 26);
                }
                return s;
            }

            async function exportarExcelVolumetriaHome() {
                if (typeof ExcelJS === 'undefined') {
                    alert('A biblioteca ExcelJS não pôde ser carregada. Verifique a conexão com a internet/CDN.');
                    return;
                }

                const snap = lastHomeSnapshot || coletarSnapshotVolumetriaHome();
                const areasExport = snap.areas.filter(a => a.daily.length > 0);
                if (!areasExport.length) {
                    alert('Não há dados de volumetria carregados no período selecionado para exportar.');
                    return;
                }

                const wb = new ExcelJS.Workbook();
                wb.creator = 'Dashboard Saúde da Operação';
                wb.created = new Date();

                const thinBorder = {
                    top: { style: 'thin', color: { argb: 'FFBFBFBF' } },
                    left: { style: 'thin', color: { argb: 'FFBFBFBF' } },
                    bottom: { style: 'thin', color: { argb: 'FFBFBFBF' } },
                    right: { style: 'thin', color: { argb: 'FFBFBFBF' } }
                };

                // =============================================================
                // ABA 1: VOLUMETRIA DIÁRIA (LAYOUT LADO A LADO DA PLANILHA)
                // =============================================================
                const ws = wb.addWorksheet('Volumetria Diaria', {
                    views: [{ state: 'frozen', ySplit: 3 }]
                });

                const firstDataRow = 4;
                const totalDataSlots = Math.max(22, ...areasExport.map(a => a.daily.length));
                const lastDataRow = firstDataRow + totalDataSlots - 1;
                const parcialRow = lastDataRow + 2; // 1 linha em branco antes de PARCIAL (como no modelo)
                const totalRow = parcialRow + 2;    // 1 linha em branco antes de TOTAL

                ws.getRow(2).height = 22;
                ws.getRow(3).height = 24;
                ws.getRow(parcialRow).height = 22;
                ws.getRow(totalRow).height = 24;

                let colCursor = 2; // Começa na coluna B (deixa A como margem)
                ws.getColumn(1).width = 3;

                areasExport.forEach((area, idx) => {
                    const cDate = colCursor;
                    const cQtd = colCursor + 1;
                    const cFin = colCursor + 2;
                    const lQtd = excelColLetter(cQtd);
                    const lFin = excelColLetter(cFin);

                    ws.getColumn(cDate).width = 13;
                    ws.getColumn(cQtd).width = 14;
                    ws.getColumn(cFin).width = 24;

                    // Linha 2: Cabeçalho mesclado com nome da área
                    ws.mergeCells(2, cDate, 2, cFin);
                    const areaCell = ws.getCell(2, cDate);
                    areaCell.value = area.label;
                    areaCell.font = { name: 'Calibri', size: 11, bold: true, color: { argb: 'FF1F2937' } };
                    areaCell.alignment = { horizontal: 'center', vertical: 'middle' };
                    areaCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFD9D9D9' } };
                    for (let c = cDate; c <= cFin; c++) ws.getCell(2, c).border = thinBorder;

                    // Linha 3: Subcabeçalho escuro (Data | Quantidade | Financeiro)
                    ['Data', 'Quantidade', 'Financeiro'].forEach((lbl, offset) => {
                        const cell = ws.getCell(3, cDate + offset);
                        cell.value = lbl;
                        cell.font = { name: 'Calibri', size: 11, bold: true, color: { argb: 'FFFFFFFF' } };
                        cell.alignment = { horizontal: 'center', vertical: 'middle' };
                        cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF3B3838' } };
                        cell.border = thinBorder;
                    });

                    // Linhas diárias (com grade completa até lastDataRow)
                    for (let r = 0; r < totalDataSlots; r++) {
                        const rowNum = firstDataRow + r;
                        const item = area.daily[r];

                        const cellD = ws.getCell(rowNum, cDate);
                        const cellQ = ws.getCell(rowNum, cQtd);
                        const cellF = ws.getCell(rowNum, cFin);

                        if (item) {
                            const [yy, mm, dd] = item.dateStr.split('-').map(Number);
                            cellD.value = new Date(yy, mm - 1, dd);
                            cellD.numFmt = 'dd/mm/yyyy';
                            cellQ.value = item.qtd;
                            cellQ.numFmt = '#,##0';
                            cellF.value = item.fin;
                            cellF.numFmt = '#,##0.00';
                        }

                        cellD.alignment = { horizontal: 'center', vertical: 'middle' };
                        cellQ.alignment = { horizontal: 'right', vertical: 'middle' };
                        cellF.alignment = { horizontal: 'right', vertical: 'middle' };

                        [cellD, cellQ, cellF].forEach(c => {
                            c.font = { name: 'Calibri', size: 10.5, color: { argb: 'FF1F2937' } };
                            c.border = thinBorder;
                            if (r % 2 === 1) {
                                c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFF7F8FA' } };
                            }
                        });
                    }

                    // Linha PARCIAL (com fórmulas reais =SUM)
                    const pLbl = ws.getCell(parcialRow, cDate);
                    const pQtd = ws.getCell(parcialRow, cQtd);
                    const pFin = ws.getCell(parcialRow, cFin);

                    pLbl.value = 'PARCIAL';
                    pQtd.value = { formula: `SUM(${lQtd}${firstDataRow}:${lQtd}${lastDataRow})`, result: area.totalQtd };
                    pFin.value = { formula: `SUM(${lFin}${firstDataRow}:${lFin}${lastDataRow})`, result: area.totalFin };
                    pQtd.numFmt = '#,##0';
                    pFin.numFmt = '#,##0.00';

                    pLbl.alignment = { horizontal: 'center', vertical: 'middle' };
                    pQtd.alignment = { horizontal: 'right', vertical: 'middle' };
                    pFin.alignment = { horizontal: 'right', vertical: 'middle' };

                    [pLbl, pQtd, pFin].forEach(c => {
                        c.font = { name: 'Calibri', size: 11, bold: true, color: { argb: 'FF9C0006' } };
                        c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFFCE4D6' } };
                        c.border = {
                            top: { style: 'medium', color: { argb: 'FFE05A47' } },
                            bottom: { style: 'thin', color: { argb: 'FFE05A47' } },
                            left: { style: 'thin', color: { argb: 'FFE05A47' } },
                            right: { style: 'thin', color: { argb: 'FFE05A47' } }
                        };
                    });

                    // Linha TOTAL (faixa coral/vermelha estilo planilha de referência)
                    const tLbl = ws.getCell(totalRow, cDate);
                    const tQtd = ws.getCell(totalRow, cQtd);
                    const tFin = ws.getCell(totalRow, cFin);

                    tLbl.value = 'TOTAL';
                    tQtd.value = { formula: `${lQtd}${parcialRow}`, result: area.totalQtd };
                    tFin.value = { formula: `${lFin}${parcialRow}`, result: area.totalFin };
                    tQtd.numFmt = '#,##0';
                    tFin.numFmt = '#,##0.00';

                    tLbl.alignment = { horizontal: 'center', vertical: 'middle' };
                    tQtd.alignment = { horizontal: 'right', vertical: 'middle' };
                    tFin.alignment = { horizontal: 'right', vertical: 'middle' };

                    [tLbl, tQtd, tFin].forEach(c => {
                        c.font = { name: 'Calibri', size: 11, bold: true, color: { argb: 'FFFFFFFF' } };
                        c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFE05A47' } };
                        c.border = thinBorder;
                    });

                    // Coluna separadora entre blocos
                    colCursor += 3;
                    if (idx < areasExport.length - 1) {
                        ws.getColumn(colCursor).width = 3;
                        colCursor += 1;
                    }
                });

                // =============================================================
                // ABA 2: RESUMO CONSOLIDADO POR ÁREA
                // =============================================================
                const wsRes = wb.addWorksheet('Resumo Consolidado');
                wsRes.columns = [
                    { header: 'Área', key: 'area', width: 18 },
                    { header: 'Período', key: 'periodo', width: 22 },
                    { header: 'Dias Úteis', key: 'dias', width: 12 },
                    { header: 'Quantidade Total', key: 'qtd', width: 18 },
                    { header: 'Média Diária', key: 'media', width: 16 },
                    { header: 'Financeiro Total (R$)', key: 'fin', width: 26 },
                    { header: 'Ticket Médio (R$)', key: 'ticket', width: 22 },
                    { header: '% Share (Qtd)', key: 'share', width: 15 }
                ];

                const hRow = wsRes.getRow(1);
                hRow.height = 24;
                hRow.eachCell(cell => {
                    cell.font = { name: 'Calibri', size: 11, bold: true, color: { argb: 'FFFFFFFF' } };
                    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF1F2937' } };
                    cell.alignment = { horizontal: 'center', vertical: 'middle' };
                    cell.border = thinBorder;
                });

                const lastResRow = areasExport.length + 1;
                const totalResRowNum = lastResRow + 1;

                areasExport.forEach((a, i) => {
                    const rNum = i + 2;
                    const row = wsRes.addRow({
                        area: a.label,
                        periodo: snap.periodoLabel,
                        dias: a.dias,
                        qtd: a.totalQtd,
                        media: { formula: `IF(C${rNum}>0,D${rNum}/C${rNum},0)`, result: a.mediaDia },
                        fin: a.totalFin,
                        ticket: { formula: `IF(D${rNum}>0,F${rNum}/D${rNum},0)`, result: a.ticket },
                        share: { formula: `IF($D$${totalResRowNum}>0,D${rNum}/$D$${totalResRowNum},0)`, result: snap.grandQtd ? a.totalQtd / snap.grandQtd : 0 }
                    });
                    row.getCell(3).numFmt = '#,##0';
                    row.getCell(4).numFmt = '#,##0';
                    row.getCell(5).numFmt = '#,##0.0';
                    row.getCell(6).numFmt = '#,##0.00';
                    row.getCell(7).numFmt = '#,##0.00';
                    row.getCell(8).numFmt = '0.0%';
                    row.eachCell(c => {
                        c.font = { name: 'Calibri', size: 10.5 };
                        c.border = thinBorder;
                    });
                });

                const totResRow = wsRes.addRow({
                    area: 'TOTAL GERAL',
                    periodo: snap.periodoLabel,
                    dias: snap.allDates.length,
                    qtd: { formula: `SUM(D2:D${lastResRow})`, result: snap.grandQtd },
                    media: { formula: `IF(C${totalResRowNum}>0,D${totalResRowNum}/C${totalResRowNum},0)`, result: snap.allDates.length ? snap.grandQtd / snap.allDates.length : 0 },
                    fin: { formula: `SUM(F2:F${lastResRow})`, result: snap.grandFin },
                    ticket: { formula: `IF(D${totalResRowNum}>0,F${totalResRowNum}/D${totalResRowNum},0)`, result: snap.grandQtd ? snap.grandFin / snap.grandQtd : 0 },
                    share: 1
                });
                totResRow.height = 24;
                totResRow.getCell(3).numFmt = '#,##0';
                totResRow.getCell(4).numFmt = '#,##0';
                totResRow.getCell(5).numFmt = '#,##0.0';
                totResRow.getCell(6).numFmt = '#,##0.00';
                totResRow.getCell(7).numFmt = '#,##0.00';
                totResRow.getCell(8).numFmt = '0.0%';
                totResRow.eachCell(c => {
                    c.font = { name: 'Calibri', size: 11, bold: true, color: { argb: 'FFFFFFFF' } };
                    c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFE05A47' } };
                    c.border = thinBorder;
                });

                // Download do .xlsx
                const buffer = await wb.xlsx.writeBuffer();
                const blob = new Blob([buffer], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' });
                const url = URL.createObjectURL(blob);
                const a = document.createElement('a');
                const sufixo = snap.mesSel !== 'GLOBAL' ? snap.mesSel : toYMDRV(new Date());
                a.href = url;
                a.download = `Volumetria_Consolidada_${sufixo}.xlsx`;
                a.click();
                URL.revokeObjectURL(url);
            }
