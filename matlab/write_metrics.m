function write_metrics(fid, tag, t, Y, p)
% Терминальные показатели решения в файл (строки вида <tag>_<имя>=<значение>).
    z = Y(:, end);
    x1 = z(1); x2 = z(2); x3 = z(3); x4 = z(4);
    R = sqrt(x1^2 + x2^2);
    Rt = sqrt(Y(1,:).^2 + Y(2,:).^2);
    H = Rt - p.Rm;
    Vn = (Y(1,:).*Y(4,:) - Y(2,:).*Y(3,:)) ./ Rt;
    Vr = (Y(1,:).*Y(3,:) + Y(2,:).*Y(4,:)) ./ Rt;
    u = -Y(12,:) / (2*p.T);
    if p.use_sat && isfinite(p.Umax)
        u = max(min(u, p.Umax), -p.Umax);
    end
    J = trapz(t, (H/p.h_ref).^2 + (Vn/p.Vn_ref).^2 + (Vr/p.Vr_ref).^2 + u.^2);
    trans = (z(7)*x2 - z(8)*x1 + z(9)*x4 - z(10)*x3) / R;

    % Первый интеграл Lambda = x2*l1 - x1*l2 + x4*l3 - x3*l4 = 0 на всей траектории,
    % откуда l1(0) = -Vn0*l4(0)/(Rm+h0).
    Lambda = Y(2,:).*Y(7,:) - Y(1,:).*Y(8,:) + Y(4,:).*Y(9,:) - Y(3,:).*Y(10,:);
    l1_formula = Y(3,1) * Y(10,1) / Y(2,1);

    fprintf(fid, '%s_normF=%.3e\n', tag, norm(residual_terminal(z, p)));
    fprintf(fid, '%s_lambda1_0=%.10e\n', tag, Y(7,1));
    fprintf(fid, '%s_lambda1_0_formula=%.10e\n', tag, l1_formula);
    fprintf(fid, '%s_maxabs_Lambda=%.3e\n', tag, max(abs(Lambda)));
    fprintf(fid, '%s_maxabs_x2_lambda1=%.3e\n', tag, max(abs(Y(2,:).*Y(7,:))));
    fprintf(fid, '%s_h_tf=%.6f\n', tag, H(end));
    fprintf(fid, '%s_Vn_tf=%.6f\n', tag, Vn(end));
    fprintf(fid, '%s_Vr_tf=%.6f\n', tag, Vr(end));
    fprintf(fid, '%s_lambda5_tf=%.3e\n', tag, z(11));
    fprintf(fid, '%s_lambda6_tf=%.3e\n', tag, z(12));
    fprintf(fid, '%s_transversality=%.3e\n', tag, trans);
    fprintf(fid, '%s_J=%.4f\n', tag, J);
    fprintf(fid, '%s_max_u_deg=%.4f\n', tag, rad2deg(max(abs(u))));
    fprintf(fid, '%s_min_h=%.3f\n', tag, min(H));
    fprintf(fid, '%s_m_tf=%.3f\n', tag, z(5));
    fprintf(fid, '%s_theta_tf_deg=%.4f\n', tag, rad2deg(z(6)));
    fprintf(fid, '%s_lambda0=%s\n', tag, sprintf('%.16e ', Y(7:12, 1)));
end
