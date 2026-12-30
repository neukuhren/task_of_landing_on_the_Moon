function F = residual_terminal(z, p)
% Вектор нормированных терминальных невязок (6 шт.) для варианта 15.
    x1 = z(1); x2 = z(2); x3 = z(3); x4 = z(4);
    R = sqrt(x1^2 + x2^2);
    H = R - p.Rm;
    Vr = (x1*x3 + x2*x4) / R;
    Vn = (x1*x4 - x2*x3) / R;

    l1 = z(7); l2 = z(8); l3 = z(9); l4 = z(10); l5 = z(11); l6 = z(12);
    % Трансверсальность: lambda ортогонален касательной к терминальному многообразию
    % при свободном азимуте (h, Vn, Vr фиксированы).
    trans = (l1*x2 - l2*x1 + l3*x4 - l4*x3) / R;

    F = [(H - p.h_term) / p.resScale(1);
         (Vn - p.Vn_term) / p.resScale(2);
         (Vr - p.Vr_term) / p.resScale(3);
         l5 / p.resScale(4);
         l6 / p.resScale(5);
         trans / p.resScale(6)];
end