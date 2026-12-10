SetFactory("OpenCASCADE");

// Abaqus Benchmark 1.19.3 Dimensions (m)
L  = 0.2286;
W  = 0.0762;
B  = 0.0254;
S  = 0.2032;     // Support span
d  = 0.06604;    // Notch offset from midspan
a0 = 0.0190;     // Initial notch depth
w_notch = 0.0008;
pad   = 0.0060;  // 3 mm contact strip width for supports & striker
pad_h = 0.0060;  // 3 mm thickness/height for Body 2 elastic pad volumes

// Base beam block centered in X: [-L/2, L/2]
Box(1) = {-L/2, 0, 0, L, W, B};

// Offset edge notch at x = d
Box(2) = {d - w_notch/2, 0, 0, w_notch, a0, B};
BooleanDifference(3) = { Volume{1}; Delete; }{ Volume{2}; Delete; };

// 3D pad volumes embedded at bottom supports (y = 0) and top striker (y = W)
Box(100) = {-S/2 - pad/2, 0,         0, pad, pad_h, B};
Box(101) = { S/2 - pad/2, 0,         0, pad, pad_h, B};
Box(102) = {-pad/2,       W - pad_h, 0, pad, pad_h, B};

// 3D CrackZone volume enclosing the trajectory from the notch tip to midspan
// Extends from y = a0 - 0.002 up to y = W - pad_h so it meets the top pad cleanly
//cz_xmin = -0.005;
//cz_xmax =  d + 0.010;
//cz_ymin =  a0 - 0.002;
//cz_ymax =  W - pad_h;
cz_xmin = 0.05;
cz_xmax = 0.08;
cz_ymin =  0.0;
cz_ymax =  0.04;
Box(103) = {cz_xmin, cz_ymin, 0, cz_xmax - cz_xmin, cz_ymax - cz_ymin, B};

// Fragment beam, pad volumes, and crack zone to create conformal interfaces
BooleanFragments{ Volume{3}; Delete; }{ Volume{100, 101, 102, 103}; Delete; }

// Mesh refinement box matching the crack zone
Field[1] = Box;
Field[1].VIn  = 0.0015;  // 1.5 mm in fracture zone
Field[1].VOut = 0.0060;  // 6.0 mm in bulk
Field[1].XMin = cz_xmin - 0.005;
Field[1].XMax = cz_xmax + 0.005;
Field[1].YMin = 0.000;
Field[1].YMax = W;
Field[1].ZMin = 0.000;
Field[1].ZMax = B;
Background Field = 1;

// Select Body 2 (Pads) and Body 3 (CrackZone), then subtract both from total volumes for Body 1 (Beam)
v_pad1() = Volume In BoundingBox{-S/2 - pad, -1e-4, -1e-4, -S/2 + pad, pad_h + 1e-4, B + 1e-4};
v_pad2() = Volume In BoundingBox{ S/2 - pad, -1e-4, -1e-4,  S/2 + pad, pad_h + 1e-4, B + 1e-4};
v_pad3() = Volume In BoundingBox{-pad, W - pad_h - 1e-4, -1e-4, pad, W + 1e-4, B + 1e-4};
v_pads() = {v_pad1(), v_pad2(), v_pad3()};

v_crack() = Volume In BoundingBox{cz_xmin - 1e-4, cz_ymin - 1e-4, -1e-4, cz_xmax + 1e-4, cz_ymax + 1e-4, B + 1e-4};

v_beam() = Volume{:};
v_beam() -= {v_pads(), v_crack()};

Physical Volume("Beam", 1)      = {v_beam()};
Physical Volume("Pads", 2)      = {v_pads()};
Physical Volume("CrackZone", 3) = {v_crack()};

// Exterior contact surfaces on the outer faces of Body 2
s_left()  = Surface In BoundingBox{-S/2 - pad, -1e-4, -1e-4, -S/2 + pad, 1e-4, B + 1e-4};
s_right() = Surface In BoundingBox{ S/2 - pad, -1e-4, -1e-4,  S/2 + pad, 1e-4, B + 1e-4};
striker() = Surface In BoundingBox{-pad, W - 1e-4, -1e-4, pad, W + 1e-4, B + 1e-4};

Physical Surface("SupportLeft", 2)  = {s_left()};
Physical Surface("SupportRight", 3) = {s_right()};
Physical Surface("ImpactLine", 4)   = {striker()};

Mesh 3;
Save "beam_impact_3d.msh";
