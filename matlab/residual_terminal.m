function F = residual_terminal(z, p)
% Вектор нормированных терминальных невязок (6 шт.) для варианта 15.
    x1 = z(1); x2 = z(2); x3 = z(3); x4 = z(4);
    R = sqrt(x1^2 + x2^2);
    H = R - p.Rm;
    Vr = (x1*x3 + x2*x4) / R;
    Vn = (x1*x4 - x2*x3) / R;

    l1 = z(7); l3 = z(9); l4 = z(10); l5 = z(11); l6 = z(12);
    phi1 = x2 / R^2;
    trans = l1 + l3*x4*phi1 - l4*x3*phi1;

    F = [(H - p.h_term) / p.resScale(1);
         (Vn - p.Vn_term) / p.resScale(2);
         (Vr - p.Vr_term) / p.resScale(3);
         l5 / p.resScale(4);
         l6 / p.resScale(5);
         trans / p.resScale(6)];
end