function dX = f_state(X, u, p)
% Уравнения состояния модели 2 при заданном управлении u (по столбцам).
    x1 = X(1,:); x2 = X(2,:); x5 = X(5,:); x6 = X(6,:);
    R = sqrt(x1.^2 + x2.^2);
    psi = x6 + atan2(x1, x2);
    dX = [X(3,:);
          X(4,:);
          -p.mu * x1 ./ R.^3 - p.P ./ x5 .* cos(psi);
          -p.mu * x2 ./ R.^3 + p.P ./ x5 .* sin(psi);
          -p.K * p.P * ones(size(x5));
          (u - x6) / p.T];
end
