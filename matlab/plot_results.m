function plot_results(t, Y, p, prefix, outDir)
% Графики состояния, траектории, управления и lambda (LineWidth = 2).
% Зелёный маркер — начало, красный — заданное терминальное значение.
    if nargin < 5
        outDir = '';
    end

    x1 = Y(1,:); x2 = Y(2,:);
    m = Y(5,:);
    th = rad2deg(Y(6,:));
    R = sqrt(x1.^2 + x2.^2);
    H = R - p.Rm;
    Vr = (x1.*Y(3,:) + x2.*Y(4,:)) ./ R;
    Vn = (x1.*Y(4,:) - x2.*Y(3,:)) ./ R;
    u_rad = -Y(12,:) / (2*p.T);
    if p.use_sat && isfinite(p.Umax)
        u_rad = max(min(u_rad, p.Umax), -p.Umax);
    end
    u = rad2deg(u_rad);
    lam = Y(7:12,:);

    lw = 2;
    tag = strrep(prefix, ' ', '_');

    % 1. Состояние
    fig1 = figure('Name', [prefix ': Состояние'], 'Color', 'w', ...
        'Position', [50 50 1200 850], 'visible', 'off');
    try
        tiledlayout(3, 2, 'TileSpacing', 'compact');
        use_tiled = true;
    catch
        use_tiled = false;
    end
    state_plots = {
        t, x1, 'x, м', 'Координата x', NaN;
        t, H,  'h, м', 'Высота h', p.h_term;
        t, Vr, 'V_r, м/с', 'Радиальная скорость V_r', p.Vr_term;
        t, Vn, 'V_n, м/с', 'Нормальная скорость V_n', p.Vn_term;
        t, m,  'm, кг', 'Масса m', NaN;
        t, th, '\theta, град', 'Угол тангажа \theta', NaN;
    };
    for k = 1:size(state_plots, 1)
        if use_tiled
            nexttile;
        else
            subplot(3, 2, k);
        end
        plot(t, state_plots{k,2}, 'LineWidth', lw);
        hold on;
        plot(t(1), state_plots{k,2}(1), 'go', 'MarkerFaceColor', 'g');
        if ~isnan(state_plots{k,5})
            plot(t(end), state_plots{k,5}, 'ro', 'MarkerFaceColor', 'r');
        end
        grid on;
        xlabel('t, с');
        ylabel(state_plots{k,3});
        title(state_plots{k,4});
    end
    save_fig(fig1, outDir, [tag '_state']);

    % 2. Траектория
    fig2 = figure('Name', [prefix ': Траектория'], 'Color', 'w', 'visible', 'off');
    plot(x1, x2, 'LineWidth', lw);
    hold on;
    plot(x1(1), x2(1), 'go', 'MarkerFaceColor', 'g', 'MarkerSize', 8);
    plot(x1(end), x2(end), 'ro', 'MarkerFaceColor', 'r', 'MarkerSize', 8);
    grid on;
    axis equal;
    xlabel('x, м');
    ylabel('y, м');
    title('Траектория полёта КА');
    legend('Траектория', 'Начальная точка', 'Конечная точка', 'Location', 'best');
    save_fig(fig2, outDir, [tag '_trajectory']);

    % 3. Управление
    fig3 = figure('Name', [prefix ': Управление'], 'Color', 'w', 'visible', 'off');
    plot(t, u, 'LineWidth', lw);
    hold on;
    plot(t(1), u(1), 'go', 'MarkerFaceColor', 'g', 'MarkerSize', 8);
    if p.use_sat && isfinite(p.Umax)
        um = rad2deg(p.Umax);
        if exist('yline', 'builtin') || exist('yline', 'file')
            yline(um, 'r--', 'LineWidth', 1.5);
            yline(-um, 'r--', 'LineWidth', 1.5);
        else
            plot([t(1) t(end)], [um um], 'r--', 'LineWidth', 1.5);
            plot([t(1) t(end)], [-um -um], 'r--', 'LineWidth', 1.5);
        end
    end
    grid on;
    xlabel('t, с');
    ylabel('u^*, град');
    title('Оптимальное управление');
    save_fig(fig3, outDir, [tag '_control']);

    % 4. Сопряжённые
    fig4 = figure('Name', [prefix ': Лямбда'], 'Color', 'w', ...
        'Position', [100 50 1200 850], 'visible', 'off');
  try
        tiledlayout(3, 2, 'TileSpacing', 'compact');
        use_tiled2 = true;
    catch
        use_tiled2 = false;
    end
    for i = 1:6
        if use_tiled2
            nexttile;
        else
            subplot(3, 2, i);
        end
        plot(t, lam(i,:), 'LineWidth', lw);
        hold on;
        plot(t(1), lam(i,1), 'go', 'MarkerFaceColor', 'g');
        if i >= 5
            % lambda5(tf) = lambda6(tf) = 0 — условия трансверсальности
            plot(t(end), 0, 'ro', 'MarkerFaceColor', 'r');
        end
        grid on;
        xlabel('t, с');
        ylabel(sprintf('\\lambda_%d', i));
        title(sprintf('\\lambda_%d(t)', i));
    end
    save_fig(fig4, outDir, [tag '_lambda']);
end

function save_fig(fig, outDir, name)
    if isempty(outDir)
        return;
    end
    if ~exist(outDir, 'dir')
        mkdir(outDir);
    end
    path = fullfile(outDir, [name '.png']);
    try
        print(fig, path, '-dpng', '-r150');
    catch
        saveas(fig, path);
    end
    % .fig формата MATLAB умеет писать только MATLAB (Octave сохраняет свой формат).
    if ~exist('OCTAVE_VERSION', 'builtin')
        set(fig, 'Visible', 'on');
        savefig(fig, fullfile(outDir, [name '.fig']));
    end
    close(fig);
end