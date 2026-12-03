function [peakheigth, column, row] = findpeaks2(map, threshold)

    arguments
        map double = 0;
        threshold (1, 1) double = 0;
    end

    % Padding:
    mapPad = -1 * Inf(size(map, 1) + 2, size(map, 2) + 2);
    mapPad(2:end - 1, 2:end - 1) = map;

    % Define Contains:
    peakHeigh = nan(1, length(map(:)));
    peakColIdx = nan(1, length(map(:)));
    peakRowIdx = nan(1, length(map(:)));

    % Find Peaks:
    peakIdx = 1;

    for vecIdx = 2:size(mapPad, 2) - 1

        for disIdx = 2:size(mapPad, 1) - 1

            if mapPad(disIdx, vecIdx) < threshold
                continue;
            end

            % Check 3 * 3
            sample = mapPad(disIdx - 1:disIdx + 1, vecIdx - 1:vecIdx + 1);

            if max(sample) <= sample(2, 2)
                peakHeigh(peakIdx) = sample(2, 2);
                peakColIdx(peakIdx) = disIdx - 1; % Substruct 1 for Depadding
                peakRowIdx(peakIdx) = vecIdx - 1; % Substruct 1 for Depadding

                peakIdx = peakIdx + 1;
            end

        end

    end

    %Return:
    peakheigth = peakHeigh(1:peakIdx - 1);
    column = peakColIdx(1:peakIdx - 1);
    row = peakRowIdx(1:peakIdx - 1);
end
