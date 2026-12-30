function print_results(t, Y, s, metric, count, tcalc, p, titleStr)
% Текстовый отчёт по траектории и терминальным показателям.
    x1 = Y(1,:); x2 = Y(2,:); x3 = Y(3,:); x4 = Y(4,:);
    R = sqrt(x1.^2 + x2.^2);
    H = R - p.Rm;
    Vr = (x1.*x3 + x2.*x4) ./ R;
    Vn = (x1.*x4 - x2.*x3) ./ R;
    u_rad = control_from_lambda(Y(12,:), p);
    J = criterion_J(t, H, Vn, Vr, u_rad, p);

    fprintf('\n--- %s (tf = %d с) ---\n', titleStr, p.tf);
    fprintf('Поколение/Итерация: %d | Невязка/Пригодность: %.6e | Время: %.2f с\n', ...
        count, metric, tcalc);
    for i = 1:6
        fprintf('lambda%d(0) = %.16e\n', i, s(i));
    end
    fprintf('h(tf)       = %.6f м (цель %.0f)\n', H(end), p.h_term);
    fprintf('Vn(tf)      = %.6f м/с (цель %.0f)\n', Vn(end), p.Vn_term);
    fprintf('Vr(tf)      = %.6f м/с (цель %.0f)\n', Vr(end), p.Vr_term);
    fprintf('m(tf)       = %.3f кг\n', Y(5, end));
    fprintf('lambda5(tf) = %.3e (цель 0)\n', Y(11, end));
    fprintf('lambda6(tf) = %.3e (цель 0)\n', Y(12, end));
    fprintf('max|u|      = %.4f град | Критерий J = %.6f\n', ...
        rad2deg(max(abs(u_rad))), J);
end

function u_rad = control_from_lambda(l6, p)
    u_rad = -l6 / (2 * p.T);
    if p.use_sat && isfinite(p.Umax)
        u_rad = max(min(u_rad, p.Umax), -p.Umax);
    end
end

function J = criterion_J(t, H, Vn, Vr, u_rad, p)
    integrand = (H/p.h_ref).^2 + (Vn/p.Vn_ref).^2 + (Vr/p.Vr_ref).^2 + u_rad.^2;
    if exist('trapz', 'builtin') || exist('trapz', 'file')
        J = trapz(t, integrand);
    else
        J = sum(integrand) * (t(end) - t(1)) / (numel(t) - 1);
    end
end