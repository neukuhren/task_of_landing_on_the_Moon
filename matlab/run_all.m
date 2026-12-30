% Последовательный прогон пристрелки и ГА (для MATLAB/Octave).
% Скрипты делают clear, поэтому путь вычисляется заново для каждого.
run(fullfile(fileparts(mfilename('fullpath')), 'PRISTRELKA_ITOGI.m'));
run(fullfile(fileparts(mfilename('fullpath')), 'GA_ITOGI.m'));
