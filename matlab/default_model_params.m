function p = default_model_params()
% Общие физические параметры варианта 15 (модель 2, tf = 500 с).
    p.P = 4414.5450;
    p.mu = 4.9028e12;
    p.K = 8e-5;
    p.T = 95;
    p.Rm = 1737400;
    p.tf = 500;
    p.resScale = [25; 2; 2; 0.5; 50; 5e4];
    p.use_sat = false;
    p.Umax = inf;
end