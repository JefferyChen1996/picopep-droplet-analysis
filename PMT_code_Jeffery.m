%dualChannelPMT for droplet analysis
%code by Ankit Jain, deMellogroup, ETH Zurich
%copyright June 2022 Ankit JAIN
%%
clear
close all  

% NOTE (publication release): the hard-coded acquisition folder path of the
% original script was replaced by the placeholder below. All analysis logic
% is unchanged. Set Path to the folder that holds your raw 'acq' files.
Path = fullfile('.', 'example_acquisition_data');
cd(Path); 

foldercell = strsplit(Path,'\');
foldername = foldercell(1, length(foldercell));

Names = dir(Path);
Index = find(contains({Names.name},'acq'));

ID = linspecer(9, 'qualitative');

%%

activate_PMT1 = 0;
activate_PMT2 = 1;

lower_limit_PMT1 = 0.01;
upper_limit_PMT1 = 0.15;

upper_droplet_width_1 = 200;
lower_droplet_width_1 = 2;

lower_limit_PMT2 = 0.03;
upper_limit_PMT2 = 0.035;

upper_droplet_width_2 = 2000;
lower_droplet_width_2 = 0;


%%
save('conditions_PMT1.mat', 'lower_limit_PMT1', 'upper_limit_PMT1', 'upper_droplet_width_1', 'lower_droplet_width_1');
save('conditions_PMT2.mat', 'lower_limit_PMT2', 'upper_limit_PMT2', 'upper_droplet_width_2', 'lower_droplet_width_2');

%%
ALL_AV_PMT2 = [];
ALL_MV_PMT2 = [];
ALL_WI_PMT2 = [];
ALL_TA_PMT2 = [];
ALL_TW_PMT2 = [];
ALL_AV_PMT1 = [];
ALL_WI_PMT1 = [];
ALL_TA_PMT1 = [];
ALL_TW_PMT1 = [];
ALL_D_PMT2 = [];
complete_PMT2 = [];
ALL_PKS_PMT2 = [];
ALL_PKS_WI_PMT2 = [];
ALL_TPKS_PMT2 = [];
ALL_TPKS_WI_PMT2 = [];
total_drop_1 = 0;
total_drop_2 = 0;
pks = 0;
totalpks = 0;
max_droplet_count = 0;
j_iter = 0;
%%


for i = 1:length(Index)
    
    disp(['File:' Names(Index(i)).name])
    filename = Names(Index(i)).name;
    fid = fopen(filename);
    read_data = fread(fid, 'uint32','b');
    all_data = double(read_data ./ 3276.8);
    PMT1 = all_data(1:3:end);
    PMT2 = all_data(2:3:end);
    SORT = all_data(3:3:end);
    complete_PMT2 = [complete_PMT2 PMT2'];
    
    
    %%
    %find the number of sorting events in the given files
    [pks, loc] = findpeaks(SORT, 'MinPeakDistance', 80);
%     figure, 
%     findpeaks(SORT, 'MinPeakDistance', 80)    
    totalpks = totalpks + length(pks);
    
    %display all the files
    figure,
    hold on
    plot(PMT1);
    plot(PMT2);
    plot(SORT);
    ax = gca;
    ax.FontSize = 20;
    title(filename,'Interpreter','none')
    hold off
    %%
    Levels_PMT1 = [lower_limit_PMT1 upper_limit_PMT1];
    Levels_PMT2 = [lower_limit_PMT2 upper_limit_PMT2];
    
    if(activate_PMT2)
        [P,INITCROSS_2,FINALCROSS_2,NEXTCROSS_2,MIDLEV_2] = pulseperiod(PMT2, 'StateLevels', Levels_PMT2);
        DROP_THIRD_2 = (FINALCROSS_2 - INITCROSS_2)/5;
        START_2 = ceil(INITCROSS_2 + DROP_THIRD_2);
        END_2 = floor(FINALCROSS_2 - DROP_THIRD_2);
    
        drop_count_2 = length(START_2);
        total_drop_2 = total_drop_2 + drop_count_2;
        S_PMT2 = zeros(1,drop_count_2);
        S1_PMT2 = zeros(1,drop_count_2);
        W_PMT2 = zeros(1,drop_count_2);
        DISTANCE_PMT2 = zeros(1,drop_count_2);
        sorted_pk = zeros(1, length(pks));
        sorted_pk_width = zeros(1, length(pks));
        
        for j = 1:drop_count_2
            %finding the max/mean of the droplets
            temp_2 = END_2(j) - START_2(j);
            printingstuff_2 = PMT2(START_2(j));
            S_PMT2(j) = printingstuff_2;
            S1_PMT2(j) = printingstuff_2;
            if (temp_2 >= 1)
                S1_PMT2(j) = max(PMT2(START_2(j):END_2(j)));
                max_droplet_count = max_droplet_count +1;
            end
            
            %finding the distance of the droplets
            if j == 1
                temp_3 = 0;
            else
                temp_3 = START_2(j) - END_2(j-1);
            end
            DISTANCE_PMT2(j) = temp_3;
            
            %finding the width of the droplets
            W_PMT2(j) = FINALCROSS_2(j) - INITCROSS_2(j);
        
            if j ~= drop_count_2
                for loc_iter = 1:length(pks)
                    if((END_2(j) < loc (loc_iter)) && (START_2(j+1) > loc (loc_iter)))
                        j_iter = j_iter + 1;
                        sorted_pk(j_iter) = S1_PMT2(j);
                        sorted_pk_width(j_iter) = FINALCROSS_2(j) - INITCROSS_2(j);
                    end
                end
            end
        end
        
        ALL_AV_PMT2 = [ALL_AV_PMT2; S_PMT2'];
        ALL_MV_PMT2 = [ALL_MV_PMT2; S1_PMT2'];
        ALL_WI_PMT2 = [ALL_WI_PMT2; W_PMT2'];
        ALL_D_PMT2 = [ALL_D_PMT2; DISTANCE_PMT2'];
        ALL_PKS_PMT2 = [ALL_PKS_PMT2; sorted_pk'];
        ALL_PKS_WI_PMT2 = [ALL_PKS_WI_PMT2; sorted_pk_width'];
    end
    
    
    
    
    if(activate_PMT1)
        [P,INITCROSS_1,FINALCROSS_1,NEXTCROSS_1,MIDLEV_1] = pulseperiod(PMT1, 'StateLevels', Levels_PMT1);
        DROP_THIRD_1 = (FINALCROSS_1 - INITCROSS_1)/4;
        START_1 = ceil(INITCROSS_1 + DROP_THIRD_1);
        END_1 = floor(FINALCROSS_1 - DROP_THIRD_1);
    
        drop_count_1 = length(START_1);
        total_drop_1 = total_drop_1 + drop_count_1;
        S_PMT1 = zeros(1,drop_count_1);
        W_PMT1 = zeros(1,drop_count_1);
    
        for j = 1:drop_count_1
            temp_1 = -(START_1(j) - END_1(j));
            if (temp_1>1)
                S_PMT1(j) = max(PMT1(START_1(j):END_1(j)));
            else
                printingstuff_1 = mean(PMT1(START_1(j):END_1(j)));
                S_PMT1(j) = printingstuff_1;
            end
            W_PMT1(j) = FINALCROSS_1(j) - INITCROSS_1(j);
        end  
    
        ALL_AV_PMT1 = [ALL_AV_PMT1; S_PMT1'];
        ALL_WI_PMT1 = [ALL_WI_PMT1; W_PMT1'];
    end
    

    
    fclose(fid);

end


%%
%selecting only a few droplets based on the user defined size (width) for
%the histogram display

if(activate_PMT1)
    f_1 = 1;    
    for p = 1:length(ALL_WI_PMT1)
        if (ALL_WI_PMT1(p) < upper_droplet_width_1) && (ALL_WI_PMT1(p) > lower_droplet_width_1)
            ALL_TA_PMT1(f_1) = ALL_AV_PMT1(p);
            ALL_TW_PMT1(f_1) = ALL_WI_PMT1(p);
            f_1 = f_1+1;
        end
    end
    
    number_TA2 = 0;
    for q = 1:length(ALL_TA_PMT2)
        if(ALL_TA_PMT2(q)>1)
            number_TA2 = number_TA2 + 1;
        end
    end
end
 
if(activate_PMT2)
    f = 1;    
    for p = 1:length(ALL_WI_PMT2)
        if (ALL_WI_PMT2(p) < upper_droplet_width_2) && (ALL_WI_PMT2(p) > lower_droplet_width_2)
            ALL_TA_PMT2(f) = ALL_MV_PMT2(p); 
            ALL_TW_PMT2(f) = ALL_WI_PMT2(p);
            f = f+1;
        end
    end
        
    f = 1;    
    for p = 1:length(ALL_PKS_PMT2)
        if (ALL_PKS_WI_PMT2(p) < upper_droplet_width_2) && (ALL_PKS_WI_PMT2(p) > lower_droplet_width_2)
            ALL_TPKS_WI_PMT2(f) = ALL_PKS_WI_PMT2(p); 
            ALL_TPKS_PMT2(f) = ALL_PKS_PMT2(p);
            f = f+1;
        end
    end
    
    %counting the total number of droplets above a threshold 
    number_TA2 = 0;
    user_threshold = 1;
    for q = 1:length(ALL_TA_PMT2)
        if(ALL_TA_PMT2(q) > user_threshold)
            number_TA2 = number_TA2 + 1;
        end
    end
        
end

%%


if(activate_PMT1)
    figure,
        hold on
        histogram(ALL_AV_PMT1);
        ax = gca;
        ax.FontSize = 20;
        p = string(foldername);
        xlabel('PMT Voltage (V)');
        ylabel('Number of droplets');
        hold off
    figure,
        hold on
        scatter(ALL_WI_PMT1,ALL_AV_PMT1);
        ax = gca;
        ax.FontSize = 20;
        title('Scatter - Droplet Size vs PMT voltage')
        xlabel('Droplet Size ');
        ylabel('PMT Voltage (V)');
        hold off
    figure, 
        hold on
        histogram(ALL_TA_PMT1);
        ax = gca;
        ax.FontSize = 20;
        xlabel('PMT Voltage (V)');
        ylabel('Number of Droplets');
        hold off
end

if(activate_PMT2)
    figure,
        hold on
        histogram(ALL_AV_PMT2);
        ax = gca;
        ax.FontSize = 30;
        p = string(foldername);
        xlabel('PMT Voltage (V)');
        ylabel('Number of droplets');
        hold off
    
    figure,
        hold on
        scatter(ALL_WI_PMT2, ALL_MV_PMT2,'fill','MarkerFacecolor', ID(1,:),'MarkerEdgeColor', ID(1,:), 'MarkerFacealpha', 0.2, 'MarkerEdgeAlpha', 0.2);
        scatter(ALL_TW_PMT2, ALL_TA_PMT2,'MarkerFacecolor', ID(2,:),'MarkerEdgeColor', ID(2,:));
        scatter(ALL_PKS_WI_PMT2, ALL_PKS_PMT2, 'MarkerFacecolor', ID(1,:),'MarkerEdgeColor', ID(1,:), 'MarkerFacealpha', 0.4,'MarkerEdgeAlpha', 0.4);
        scatter(ALL_TPKS_WI_PMT2, ALL_TPKS_PMT2, 'MarkerFacecolor', ID(1,:),'MarkerEdgeColor', ID(1,:), 'MarkerFacealpha', 0.4,'MarkerEdgeAlpha', 0.4);
        ax = gca;
        ax.FontSize = 30;
        ylim([0 2.5]);
        xlim([0 2000]);
        title('Scatter - Sample Time vs PMT voltage (Positive)')
        xlabel('Sample Time');
        ylabel('PMT Voltage (V)');
        hold off
  %%      
    figure,
        hold on
        histogram(ALL_TA_PMT2);
        ax = gca;
        ax.FontSize = 30;
        p = string(foldername);
        xlabel('PMT Voltage (V)');
        ylabel('Number of droplets');
        hold off
        
 %%
     figure, 
         hold on
         histogram_data = histogram(ALL_TA_PMT2);
         bar((histogram_data.BinEdges(1:end-1)+(histogram_data.BinWidth./2)), histogram_data.Values);
         cumulative_data = cumsum(histogram_data.Values);
         percentage = (-(cumulative_data - cumulative_data(end)) ./ cumulative_data(end)) .* 100;
         set(gca, 'YScale', 'log')
%        yyaxis right
%        plot((histogram_data.BinEdges(1:end-1)+(histogram_data.BinWidth./2)), percentage, 'LineWidth', 3);
         ax = gca;
         ax.FontSize = 20;
         ylim([10^-1 10^5]);
         xlim([0 3]);
         xlabel('PMT Voltage (V)');
         ylabel('Droplet Count');
         hold off
        
end
%%
save('Data_PMT1', 'ALL_AV_PMT1', 'ALL_TA_PMT1');
save('Data_PMT2', 'ALL_WI_PMT2', 'ALL_AV_PMT2', 'ALL_MV_PMT2', 'ALL_TA_PMT2');
save('Sorting','totalpks')
