        /* === HOME: VOLUMETRIA CONSOLIDADA (ESTILO PLANILHA) === */
        .home-toolbar {
            display: flex;
            justify-content: space-between;
            align-items: center;
            flex-wrap: wrap;
            gap: 12px;
            background: linear-gradient(145deg, rgba(17, 31, 57, .78), rgba(7, 14, 29, .76));
            border: 1px solid var(--border-color);
            border-radius: var(--radius);
            padding: 14px 20px;
            margin-bottom: 16px;
        }

        .home-toolbar-left,
        .home-toolbar-right {
            display: flex;
            align-items: center;
            gap: 12px;
            flex-wrap: wrap;
        }

        .home-select-mes {
            background: rgba(5, 8, 22, .9);
            border: 1px solid rgba(24, 228, 255, .28);
            color: var(--text-primary);
            padding: 7px 12px;
            border-radius: 10px;
            font-size: 11.5px;
            font-weight: 600;
            outline: none;
            width: auto;
            min-width: 190px;
        }

        .btn-excel {
            background: linear-gradient(135deg, rgba(34, 227, 163, .18), rgba(24, 228, 255, .14));
            border: 1px solid rgba(34, 227, 163, .45);
            color: #d7fff1;
            padding: 9px 16px;
            border-radius: 12px;
            cursor: pointer;
            font-size: 11.5px;
            font-weight: 700;
            display: inline-flex;
            align-items: center;
            gap: 7px;
            transition: all 0.25s;
        }

        .btn-excel:hover {
            background: linear-gradient(135deg, rgba(34, 227, 163, .32), rgba(24, 228, 255, .24));
            border-color: var(--success-green);
            transform: translateY(-1px);
        }

        .home-matrix-wrap {
            overflow-x: auto;
            border-radius: 14px;
            border: 1px solid var(--border-color);
        }

        .home-matrix-table {
            width: max-content;
            min-width: 100%;
            border-collapse: collapse;
            font-size: 11px;
            font-variant-numeric: tabular-nums;
        }

        .home-matrix-table th,
        .home-matrix-table td {
            padding: 7px 10px;
            border: 1px solid rgba(255, 255, 255, .08);
            text-align: right;
            white-space: nowrap;
        }

        .home-matrix-table th.hm-area-group {
            text-align: center;
            background: rgba(148, 163, 184, .18);
            color: #f8fafc;
            font: 700 12px 'Space Grotesk', sans-serif;
            letter-spacing: .04em;
            text-transform: uppercase;
        }

        .home-matrix-table th.hm-subhead {
            text-align: center;
            background: #141e33;
            color: #cbd5e1;
            font-size: 9.5px;
            font-weight: 700;
            text-transform: uppercase;
        }

        .home-matrix-table td.hm-date {
            text-align: center;
            color: #cbd5e1;
        }

        .home-matrix-table th.hm-sep,
        .home-matrix-table td.hm-sep {
            width: 12px;
            min-width: 12px;
            padding: 0;
            background: #050816;
            border-top: none;
            border-bottom: none;
        }

        .home-matrix-table tr.hm-parcial td {
            background: rgba(255, 92, 120, .14);
            color: #ffd0d8;
            font-weight: 700;
            border-top: 2px solid rgba(255, 92, 120, .45);
        }

        .home-matrix-table tr.hm-total td {
            background: rgba(224, 90, 71, .88);
            color: #ffffff;
            font-weight: 800;
            letter-spacing: .03em;
        }

        .home-matrix-table tr.hm-parcial td.hm-sep,
        .home-matrix-table tr.hm-total td.hm-sep {
            background: #050816;
            border: none;
        }
