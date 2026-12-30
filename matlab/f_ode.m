function dY = f_ode(Y, p)
% Правые части расширенной системы (состояние + сопряжённые) по ПМП, модель 2.
    x1 = Y(1,:); x2 = Y(2,:); x3 = Y(3,:); x4 = Y(4,:); x5 = Y(5,:); x6 = Y(6,:);
    l1 = Y(7,:); l2 = Y(8,:); l3 = Y(9,:); l4 = Y(10,:); l5 = Y(11,:); l6 = Y(12,:);

    R = sqrt(x1.^2 + x2.^2);
    phi = atan2(x1, x2);
    psi = x6 + phi;
    H = R - p.Rm;
    Vr = (x1.*x3 + x2.*x4) ./ R;
    Vn = (x1.*x4 - x2.*x3) ./ R;

    S = l3 .* sin(psi) + l4 .* cos(psi);
    D = 1/p.Vn_ref^2 - 1/p.Vr_ref^2;
    G = l3 .* x1 + l4 .* x2;

    u = -l6 / (2 * p.T);
    if p.use_sat && isfinite(p.Umax)
        u = max(min(u, p.Umax), -p.Umax);
    end

    dx1 = x3;
    dx2 = x4;
    dx3 = -p.mu * x1 ./ R.^3 - p.P ./ x5 .* cos(psi);
    dx4 = -p.mu * x2 ./ R.^3 + p.P ./ x5 .* sin(psi);
    dx5 = -p.K * p.P * ones(size(x5));
    dx6 = (u - x6) / p.T;

    % dl/dt = -dH/dx (формулы (32) отчёта)
    dl1 = -2*H.*x1./(p.h_ref^2.*R) - 2*Vr.*Vn*D.*x2./R.^2 + p.mu*l3./R.^3 ...
           - 3*p.mu*x1.*G./R.^5 - p.P*x2.*S./(x5.*R.^2);
    dl2 = -2*H.*x2./(p.h_ref^2.*R) + 2*Vr.*Vn*D.*x1./R.^2 + p.mu*l4./R.^3 ...
           - 3*p.mu*x2.*G./R.^5 + p.P*x1.*S./(x5.*R.^2);
    dl3 =  2*Vn.*x2./(p.Vn_ref^2.*R) - 2*Vr.*x1./(p.Vr_ref^2.*R) - l1;
    dl4 = -2*Vn.*x1./(p.Vn_ref^2.*R) - 2*Vr.*x2./(p.Vr_ref^2.*R) - l2;
    dl5 = -p.P .* (l3 .* cos(psi) - l4 .* sin(psi)) ./ x5.^2;
    dl6 = -p.P .* S ./ x5 + l6 / p.T;

    dY = [dx1; dx2; dx3; dx4; dx5; dx6; dl1; dl2; dl3; dl4; dl5; dl6];
end