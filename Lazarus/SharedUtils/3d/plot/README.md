# Shared3dPlot

Lazarus package `Shared3dPlot.lpk` registers `T3dPlotWidget` and
`T3dPlotSections` in the SharedUtils palette. It requires LCL, LazOpenGLContext,
the SharedUtils 3d engine and `components/chart_lzr/uOglChartFontMng`.

Pass strictly increasing X coordinates, nondecreasing Z coordinates and
row-major Y values to `T3dPlotWidget.SetData(X, Z, Values)`, where
`Values[z*Length(X)+x]` is the original sample. The widget copies the data.
`T3dPlotSections.Data` borrows `Widget.Data`: the widget must outlive the
sections. After each `SetData`, call `Sections.DataChanged`; forward the
`OnCursorChanged` events in both directions using `SetPlotCursorByIndex` to
preserve duplicate-Z row identities. Mouse interaction in the 3D plot and sections selects
real samples. The 3D widget keeps min/max extrema during display reduction.

The axes use major 1/2/5 decimal steps, with intermediate ticks supplied by
`u3dPlotTicks`. Ideas were studied in QwtPlot3D (zlib) and ImPlot3D (MIT);
the Pascal implementation is independently written, not a copy of their code.

Current limitations: 3D labels use fixed box edges and can overlap on rotation;
font atlases are rebuilt on each frame; the scene renderer uses the same colour
for shape nodes. A large data matrix is copied during loading and colour-map and
section rendering has not been performance-tested on large datasets. The WinPOS
flag, per-axis scroll/zoom and full visual interaction semantics are not yet
complete. Test interactively in the target environment before production use.
