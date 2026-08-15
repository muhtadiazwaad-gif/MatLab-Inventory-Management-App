classdef DemandCastApp < matlab.apps.AppBase
    % DemandCast - Product Demand & Inventory Forecasting Simulator
    %
    % Run:
    %   app = DemandCastApp;
    %
    % Product information is stored persistently in:
    %   DemandCastData.mat
    %
    % The Products tab allows adding, editing, deleting and saving products.

    properties (Access = public)
        UIFigure matlab.ui.Figure
        TabGroup matlab.ui.container.TabGroup
        DashboardTab matlab.ui.container.Tab
        ProductsTab matlab.ui.container.Tab
        ForecastTab matlab.ui.container.Tab
        InventoryTab matlab.ui.container.Tab
        ScenarioTab matlab.ui.container.Tab

        ProductDropDown matlab.ui.control.DropDown
        PeriodDropDown matlab.ui.control.DropDown
        DemandField matlab.ui.control.NumericEditField
        VariationDropDown matlab.ui.control.DropDown
        InitialStockField matlab.ui.control.NumericEditField
        RestockField matlab.ui.control.NumericEditField
        LeadTimeField matlab.ui.control.NumericEditField

        SimulateButton matlab.ui.control.Button
        ForecastButton matlab.ui.control.Button
        InventoryButton matlab.ui.control.Button
        ScenarioButton matlab.ui.control.Button
        ResetButton matlab.ui.control.Button

        ForecastMethodDropDown matlab.ui.control.DropDown
        ForecastMonthsField matlab.ui.control.NumericEditField

        DemandIncreaseField matlab.ui.control.NumericEditField
        ScenarioRestockField matlab.ui.control.NumericEditField
        ScenarioLeadTimeField matlab.ui.control.NumericEditField

        SalesAxes matlab.ui.control.UIAxes
        ForecastAxes matlab.ui.control.UIAxes
        InventoryAxes matlab.ui.control.UIAxes
        ScenarioAxes matlab.ui.control.UIAxes

        AvgDemandLabel matlab.ui.control.Label
        ForecastLabel matlab.ui.control.Label
        StockoutLabel matlab.ui.control.Label
        StatusLabel matlab.ui.control.Label
        ProductInfoLabel matlab.ui.control.Label
        ScenarioResultLabel matlab.ui.control.Label

        ProductTable matlab.ui.control.Table
        ProductNameField matlab.ui.control.EditField
        ProductStockField matlab.ui.control.NumericEditField
        ProductDemandField matlab.ui.control.NumericEditField
        ProductPriceField matlab.ui.control.NumericEditField
        ProductLeadField matlab.ui.control.NumericEditField

        AddProductButton matlab.ui.control.Button
        UpdateProductButton matlab.ui.control.Button
        DeleteProductButton matlab.ui.control.Button
        SaveDataButton matlab.ui.control.Button
        LoadDataButton matlab.ui.control.Button
        ClearProductButton matlab.ui.control.Button
    end

    properties (Access = private)
        Products table
        SalesData double = []
        ForecastData double = []
        InventoryData double = []
        ProductNames cell = {}
    end

    methods (Access = private)

        function startup(app)
            app.loadProductData();
            app.refreshProductUI();

            if ~isempty(app.ProductNames)
                app.ProductDropDown.Value = app.ProductNames{1};
                app.productChanged();
            end

            app.StatusLabel.Text = 'Ready. Product data is loaded from DemandCastData.mat.';
        end

        function loadProductData(app)
            fileName = 'DemandCastData.mat';

            if isfile(fileName)
                S = load(fileName);

                if isfield(S,'Products') && istable(S.Products)
                    app.Products = S.Products;
                else
                    app.createDefaultProducts();
                end
            else
                app.createDefaultProducts();
                app.saveProductData(false);
            end

            app.ensureProductColumns();
        end

        function createDefaultProducts(app)
            app.Products = table( ...
                ["Arduino Uno";"HC-SR04";"BTS7960";"MG996R";"DC Motor";"Raspberry Pi"], ...
                [150;80;40;90;120;30], ...
                [120;60;65;55;95;35], ...
                [850;180;650;900;550;8500], ...
                [1;1;2;2;2;3], ...
                'VariableNames',{'Product','CurrentStock','MonthlyDemand','UnitPrice','LeadTime'});
        end

        function ensureProductColumns(app)
            required = {'Product','CurrentStock','MonthlyDemand','UnitPrice','LeadTime'};

            if isempty(app.Products)
                app.createDefaultProducts();
                return;
            end

            % Add missing columns if an older data file is used.
            if ~ismember('Product',app.Products.Properties.VariableNames)
                app.Products.Product = strings(height(app.Products),1);
            end
            if ~ismember('CurrentStock',app.Products.Properties.VariableNames)
                app.Products.CurrentStock = zeros(height(app.Products),1);
            end
            if ~ismember('MonthlyDemand',app.Products.Properties.VariableNames)
                app.Products.MonthlyDemand = ones(height(app.Products),1)*100;
            end
            if ~ismember('UnitPrice',app.Products.Properties.VariableNames)
                app.Products.UnitPrice = zeros(height(app.Products),1);
            end
            if ~ismember('LeadTime',app.Products.Properties.VariableNames)
                app.Products.LeadTime = ones(height(app.Products),1);
            end

            % Keep only the columns used by the app and in a predictable order.
            app.Products = app.Products(:,required);
            app.Products.Product = string(app.Products.Product);
            app.Products.CurrentStock = double(app.Products.CurrentStock);
            app.Products.MonthlyDemand = double(app.Products.MonthlyDemand);
            app.Products.UnitPrice = double(app.Products.UnitPrice);
            app.Products.LeadTime = double(app.Products.LeadTime);
        end

        function saveProductData(app,showMessage)
            Products = app.Products; %#ok<NASGU>
            save('DemandCastData.mat','Products');

            if nargin > 1 && showMessage
                app.StatusLabel.Text = 'Product data saved to DemandCastData.mat.';
            end
        end

        function refreshProductUI(app)
            if isempty(app.Products)
                app.ProductNames = {};
            else
                app.ProductNames = cellstr(app.Products.Product);
            end

            app.ProductDropDown.Items = app.ProductNames;

            if ~isempty(app.ProductNames)
                if ~ismember(app.ProductDropDown.Value,app.ProductNames)
                    app.ProductDropDown.Value = app.ProductNames{1};
                end
            else
                app.ProductDropDown.Items = {'No products'};
                app.ProductDropDown.Value = 'No products';
            end

            app.ProductTable.Data = app.Products;
            app.ProductTable.ColumnName = {'Product','Current Stock','Monthly Demand','Unit Price','Lead Time'};
        end

        function productChanged(app,~)
            if isempty(app.Products) || isempty(app.ProductNames)
                return;
            end

            idx = find(strcmp(app.ProductNames,app.ProductDropDown.Value),1);
            if isempty(idx), return; end

            app.DemandField.Value = app.Products.MonthlyDemand(idx);
            app.InitialStockField.Value = app.Products.CurrentStock(idx);
            app.LeadTimeField.Value = app.Products.LeadTime(idx);

            app.ScenarioLeadTimeField.Value = app.Products.LeadTime(idx);
            app.ScenarioRestockField.Value = max(1,round(app.Products.MonthlyDemand(idx)*2));

            app.ProductInfoLabel.Text = sprintf( ...
                'Product: %s   |   Unit Price: ৳%.0f   |   Lead Time: %d month(s)', ...
                app.Products.Product(idx),app.Products.UnitPrice(idx),app.Products.LeadTime(idx));
        end

        function tableSelectionChanged(app,event)
            idx = event.Indices;

            if isempty(idx) || idx(1) > height(app.Products)
                return;
            end

            row = idx(1);
            app.ProductNameField.Value = char(app.Products.Product(row));
            app.ProductStockField.Value = app.Products.CurrentStock(row);
            app.ProductDemandField.Value = app.Products.MonthlyDemand(row);
            app.ProductPriceField.Value = app.Products.UnitPrice(row);
            app.ProductLeadField.Value = app.Products.LeadTime(row);
        end

        function clearProductFields(app)
            app.ProductNameField.Value = '';
            app.ProductStockField.Value = 0;
            app.ProductDemandField.Value = 0;
            app.ProductPriceField.Value = 0;
            app.ProductLeadField.Value = 1;
            app.ProductTable.Selection = [];
        end

        function addProduct(app)
            name = strtrim(string(app.ProductNameField.Value));

            if name == ""
                uialert(app.UIFigure,'Enter a product name.','Missing Product');
                return;
            end

            if any(strcmpi(app.Products.Product,name))
                uialert(app.UIFigure,'A product with this name already exists. Use Update instead.','Duplicate Product');
                return;
            end

            newRow = table( ...
                name, ...
                max(0,round(app.ProductStockField.Value)), ...
                max(0,round(app.ProductDemandField.Value)), ...
                max(0,app.ProductPriceField.Value), ...
                max(0,round(app.ProductLeadField.Value)), ...
                'VariableNames',{'Product','CurrentStock','MonthlyDemand','UnitPrice','LeadTime'});

            app.Products = [app.Products; newRow];
            app.saveProductData(false);
            app.refreshProductUI();

            app.ProductDropDown.Value = char(name);
            app.productChanged();

            app.StatusLabel.Text = sprintf('Added product: %s',name);
            app.clearProductFields();
        end

        function updateProduct(app)
            idx = app.ProductTable.Selection;

            if isempty(idx)
                uialert(app.UIFigure,'Select a product in the table first.','No Product Selected');
                return;
            end

            row = idx(1);

            name = strtrim(string(app.ProductNameField.Value));
            if name == ""
                uialert(app.UIFigure,'Product name cannot be empty.','Invalid Product');
                return;
            end

            duplicateRows = find(strcmpi(app.Products.Product,name));
            if any(duplicateRows ~= row)
                uialert(app.UIFigure,'Another product already has this name.','Duplicate Product');
                return;
            end

            app.Products.Product(row) = name;
            app.Products.CurrentStock(row) = max(0,round(app.ProductStockField.Value));
            app.Products.MonthlyDemand(row) = max(0,round(app.ProductDemandField.Value));
            app.Products.UnitPrice(row) = max(0,app.ProductPriceField.Value);
            app.Products.LeadTime(row) = max(0,round(app.ProductLeadField.Value));

            app.saveProductData(false);
            app.refreshProductUI();

            app.ProductDropDown.Value = char(name);
            app.productChanged();

            app.StatusLabel.Text = sprintf('Updated product: %s',name);
        end

        function deleteProduct(app)
            idx = app.ProductTable.Selection;

            if isempty(idx)
                uialert(app.UIFigure,'Select a product in the table first.','No Product Selected');
                return;
            end

            row = idx(1);
            name = app.Products.Product(row);

            answer = uiconfirm(app.UIFigure, ...
                sprintf('Delete "%s"?',name), ...
                'Confirm Delete', ...
                'Options',{'Delete','Cancel'}, ...
                'DefaultOption',2,'CancelOption',2);

            if strcmp(answer,'Delete')
                app.Products(row,:) = [];
                app.saveProductData(false);
                app.refreshProductUI();

                if ~isempty(app.ProductNames)
                    app.ProductDropDown.Value = app.ProductNames{1};
                    app.productChanged();
                end

                app.clearProductFields();
                app.StatusLabel.Text = sprintf('Deleted product: %s',name);
            end
        end

        function simulateSales(app)
            if isempty(app.Products)
                uialert(app.UIFigure,'Add at least one product first.','No Products');
                return;
            end

            n = str2double(app.PeriodDropDown.Value);
            base = app.DemandField.Value;

            switch app.VariationDropDown.Value
                case 'Low'
                    noise = 0.08;
                case 'Medium'
                    noise = 0.18;
                otherwise
                    noise = 0.30;
            end

            rng('shuffle');
            t = (1:n)';
            seasonal = 1 + 0.12*sin(2*pi*t/12 + rand*2*pi);
            trend = 1 + 0.003*(t-1);
            randomPart = 1 + noise*randn(n,1);

            sales = round(max(0,base .* seasonal .* trend .* randomPart));
            app.SalesData = sales;

            cla(app.SalesAxes);
            plot(app.SalesAxes,t,sales,'-o','LineWidth',1.5,'MarkerSize',4);
            grid(app.SalesAxes,'on');
            xlabel(app.SalesAxes,'Month');
            ylabel(app.SalesAxes,'Units Sold');
            title(app.SalesAxes,'Simulated Monthly Sales');

            app.AvgDemandLabel.Text = sprintf('Average Demand: %.1f units/month',mean(sales));
            app.StatusLabel.Text = sprintf('Generated %d months of simulated sales for %s.', ...
                n,app.ProductDropDown.Value);

            app.ForecastData = [];
            app.InventoryData = [];
        end

        function forecastDemand(app)
            if isempty(app.SalesData)
                uialert(app.UIFigure,'Generate sales data first.','No Data');
                return;
            end

            k = max(1,min(24,round(app.ForecastMonthsField.Value)));
            method = app.ForecastMethodDropDown.Value;
            y = app.SalesData(:);
            n = numel(y);
            forecast = zeros(k,1);

            switch method
                case 'Moving Average'
                    window = min(3,n);
                    for i = 1:k
                        if i == 1
                            history = y;
                        else
                            history = [y; forecast(1:i-1)];
                        end
                        forecast(i) = mean(history(max(1,end-window+1):end));
                    end

                case 'Weighted Moving Average'
                    window = min(3,n);
                    weights = (1:window)';
                    for i = 1:k
                        if i == 1
                            history = y;
                        else
                            history = [y; forecast(1:i-1)];
                        end
                        h = history(max(1,end-window+1):end);
                        w = weights(end-numel(h)+1:end);
                        forecast(i) = sum(h.*w)/sum(w);
                    end

                otherwise
                    x = (1:n)';
                    p = polyfit(x,y,1);
                    forecast = polyval(p,(n+1:n+k)');
                    forecast = max(0,forecast);
            end

            forecast = round(max(0,forecast));
            app.ForecastData = forecast;

            cla(app.ForecastAxes);
            plot(app.ForecastAxes,1:n,y,'-o','LineWidth',1.3,'MarkerSize',3);
            hold(app.ForecastAxes,'on');
            plot(app.ForecastAxes,n+1:n+k,forecast,'--s','LineWidth',1.8,'MarkerSize',4);
            xline(app.ForecastAxes,n,'--','Forecast Start');
            hold(app.ForecastAxes,'off');
            grid(app.ForecastAxes,'on');
            xlabel(app.ForecastAxes,'Month');
            ylabel(app.ForecastAxes,'Units');
            title(app.ForecastAxes,[method ' Forecast']);
            legend(app.ForecastAxes,{'Historical','Forecast'},'Location','best');

            app.ForecastLabel.Text = sprintf('Next-month Forecast: %d units',forecast(1));
            app.StatusLabel.Text = sprintf('%s forecast generated.',method);
        end

        function simulateInventory(app)
            if isempty(app.SalesData)
                uialert(app.UIFigure,'Generate sales data first.','No Data');
                return;
            end

            initial = max(0,round(app.InitialStockField.Value));
            restock = max(0,round(app.RestockField.Value));
            lead = max(0,round(app.LeadTimeField.Value));

            if isempty(app.ForecastData)
                app.ForecastData = round(mean(app.SalesData)*ones(6,1));
            end

            demand = [app.SalesData(:); app.ForecastData(:)];
            stock = zeros(numel(demand),1);
            current = initial;
            stockouts = 0;

            for i = 1:numel(demand)
                current = current - demand(i);

                if current < 0
                    stockouts = stockouts + 1;
                    current = 0;
                end

                if restock > 0 && i > lead && mod(i-lead,max(1,lead+1)) == 0
                    current = current + restock;
                end

                stock(i) = current;
            end

            app.InventoryData = stock;

            cla(app.InventoryAxes);
            plot(app.InventoryAxes,1:numel(stock),stock,'-o','LineWidth',1.5,'MarkerSize',3);
            hold(app.InventoryAxes,'on');
            yline(app.InventoryAxes,0,'--','Stockout Level');
            hold(app.InventoryAxes,'off');
            grid(app.InventoryAxes,'on');
            xlabel(app.InventoryAxes,'Month');
            ylabel(app.InventoryAxes,'Units in Stock');
            title(app.InventoryAxes,['Inventory Simulation - ' app.ProductDropDown.Value]);

            app.StockoutLabel.Text = sprintf('Stockout Months: %d',stockouts);
            app.StatusLabel.Text = sprintf('Inventory simulation completed for %s.',app.ProductDropDown.Value);
        end

        function runScenario(app)
            if isempty(app.SalesData)
                uialert(app.UIFigure,'Generate sales data first.','No Data');
                return;
            end

            increase = app.DemandIncreaseField.Value/100;
            restock = max(0,round(app.ScenarioRestockField.Value));
            lead = max(0,round(app.ScenarioLeadTimeField.Value));

            baseDemand = app.SalesData(:);
            scenarioDemand = round(baseDemand*(1+increase));

            initial = max(0,round(app.InitialStockField.Value));
            stock = zeros(numel(scenarioDemand),1);
            current = initial;
            stockouts = 0;

            for i = 1:numel(scenarioDemand)
                current = current - scenarioDemand(i);

                if current < 0
                    stockouts = stockouts + 1;
                    current = 0;
                end

                if restock > 0 && i > lead && mod(i-lead,max(1,lead+1)) == 0
                    current = current + restock;
                end

                stock(i) = current;
            end

            cla(app.ScenarioAxes);
            plot(app.ScenarioAxes,1:numel(baseDemand),baseDemand,'LineWidth',1.4);
            hold(app.ScenarioAxes,'on');
            plot(app.ScenarioAxes,1:numel(scenarioDemand),scenarioDemand,'--','LineWidth',1.6);
            hold(app.ScenarioAxes,'off');
            grid(app.ScenarioAxes,'on');
            xlabel(app.ScenarioAxes,'Month');
            ylabel(app.ScenarioAxes,'Units');
            title(app.ScenarioAxes,'Demand Scenario');
            legend(app.ScenarioAxes,{'Original','Scenario'},'Location','best');

            app.ScenarioResultLabel.Text = sprintf( ...
                'Scenario: %+0.1f%% demand | Stockouts: %d | Ending Stock: %d units', ...
                app.DemandIncreaseField.Value,stockouts,round(stock(end)));

            app.StatusLabel.Text = 'What-if scenario completed.';
        end

        function resetApp(app)
            app.SalesData = [];
            app.ForecastData = [];
            app.InventoryData = [];

            cla(app.SalesAxes);
            cla(app.ForecastAxes);
            cla(app.InventoryAxes);
            cla(app.ScenarioAxes);

            app.AvgDemandLabel.Text = 'Average Demand: --';
            app.ForecastLabel.Text = 'Next-month Forecast: --';
            app.StockoutLabel.Text = 'Stockout Months: --';
            app.ScenarioResultLabel.Text = 'Run a scenario to compare demand.';
            app.StatusLabel.Text = 'Simulation reset. Product data was not changed.';
        end
    end

    methods (Access = public)

        function app = DemandCastApp
            app.UIFigure = uifigure('Visible','off');
            app.UIFigure.Position = [100 100 1200 750];
            app.UIFigure.Name = 'DemandCast - Product Demand & Inventory Forecasting';

            app.TabGroup = uitabgroup(app.UIFigure,'Position',[10 55 1180 680]);

            app.DashboardTab = uitab(app.TabGroup,'Title','Dashboard');
            app.ProductsTab = uitab(app.TabGroup,'Title','Products');
            app.ForecastTab = uitab(app.TabGroup,'Title','Sales & Forecast');
            app.InventoryTab = uitab(app.TabGroup,'Title','Inventory');
            app.ScenarioTab = uitab(app.TabGroup,'Title','What-If Scenario');

            % ---------- Dashboard ----------
            uilabel(app.DashboardTab,'Position',[25 615 100 22],'Text','Product');
            app.ProductDropDown = uidropdown(app.DashboardTab,'Position',[25 585 210 30], ...
                'ValueChangedFcn',@(src,event)productChanged(app,event));

            uilabel(app.DashboardTab,'Position',[260 615 110 22],'Text','Simulation Period');
            app.PeriodDropDown = uidropdown(app.DashboardTab,'Position',[260 585 130 30], ...
                'Items',{'6','12','18','24'},'Value','12');

            uilabel(app.DashboardTab,'Position',[415 615 120 22],'Text','Avg. Monthly Demand');
            app.DemandField = uieditfield(app.DashboardTab,'numeric','Position',[415 585 130 30], ...
                'Limits',[0 Inf],'Value',120);

            uilabel(app.DashboardTab,'Position',[570 615 100 22],'Text','Variation');
            app.VariationDropDown = uidropdown(app.DashboardTab,'Position',[570 585 120 30], ...
                'Items',{'Low','Medium','High'},'Value','Medium');

            app.SimulateButton = uibutton(app.DashboardTab,'push','Position',[715 585 120 30], ...
                'Text','Simulate Sales','ButtonPushedFcn',@(src,event)simulateSales(app));

            app.ResetButton = uibutton(app.DashboardTab,'push','Position',[850 585 100 30], ...
                'Text','Reset','ButtonPushedFcn',@(src,event)resetApp(app));

            app.ProductInfoLabel = uilabel(app.DashboardTab,'Position',[25 545 850 25], ...
                'Text','Product information');

            app.SalesAxes = uiaxes(app.DashboardTab,'Position',[25 170 700 350]);
            title(app.SalesAxes,'Simulated Monthly Sales');

            app.AvgDemandLabel = uilabel(app.DashboardTab,'Position',[760 450 350 35], ...
                'Text','Average Demand: --','FontSize',16,'FontWeight','bold');

            app.ForecastLabel = uilabel(app.DashboardTab,'Position',[760 390 350 35], ...
                'Text','Next-month Forecast: --','FontSize',16,'FontWeight','bold');

            app.StockoutLabel = uilabel(app.DashboardTab,'Position',[760 330 350 35], ...
                'Text','Stockout Months: --','FontSize',16,'FontWeight','bold');

            % ---------- Products ----------
            uilabel(app.ProductsTab,'Position',[25 615 180 25],'Text','Product Information', ...
                'FontSize',16,'FontWeight','bold');

            uilabel(app.ProductsTab,'Position',[25 575 100 22],'Text','Product Name');
            app.ProductNameField = uieditfield(app.ProductsTab,'text','Position',[25 545 220 30]);

            uilabel(app.ProductsTab,'Position',[265 575 100 22],'Text','Current Stock');
            app.ProductStockField = uieditfield(app.ProductsTab,'numeric','Position',[265 545 120 30], ...
                'Limits',[0 Inf]);

            uilabel(app.ProductsTab,'Position',[405 575 120 22],'Text','Monthly Demand');
            app.ProductDemandField = uieditfield(app.ProductsTab,'numeric','Position',[405 545 120 30], ...
                'Limits',[0 Inf]);

            uilabel(app.ProductsTab,'Position',[545 575 100 22],'Text','Unit Price');
            app.ProductPriceField = uieditfield(app.ProductsTab,'numeric','Position',[545 545 120 30], ...
                'Limits',[0 Inf]);

            uilabel(app.ProductsTab,'Position',[685 575 100 22],'Text','Lead Time');
            app.ProductLeadField = uieditfield(app.ProductsTab,'numeric','Position',[685 545 120 30], ...
                'Limits',[0 24],'RoundFractionalValues','on');

            app.AddProductButton = uibutton(app.ProductsTab,'push','Position',[25 500 120 30], ...
                'Text','Add Product','ButtonPushedFcn',@(src,event)addProduct(app));

            app.UpdateProductButton = uibutton(app.ProductsTab,'push','Position',[155 500 120 30], ...
                'Text','Update Product','ButtonPushedFcn',@(src,event)updateProduct(app));

            app.DeleteProductButton = uibutton(app.ProductsTab,'push','Position',[285 500 120 30], ...
                'Text','Delete Product','ButtonPushedFcn',@(src,event)deleteProduct(app));

            app.ClearProductButton = uibutton(app.ProductsTab,'push','Position',[415 500 120 30], ...
                'Text','Clear Fields','ButtonPushedFcn',@(src,event)clearProductFields(app));

            app.SaveDataButton = uibutton(app.ProductsTab,'push','Position',[545 500 120 30], ...
                'Text','Save Data','ButtonPushedFcn',@(src,event)saveProductData(app,true));

            app.LoadDataButton = uibutton(app.ProductsTab,'push','Position',[675 500 120 30], ...
                'Text','Reload Data','ButtonPushedFcn',@(src,event)loadProductDataAndRefresh(app));

            app.ProductTable = uitable(app.ProductsTab,'Position',[25 80 1050 390], ...
                'ColumnEditable',[false false false false false], ...
                'CellSelectionCallback',@(src,event)tableSelectionChanged(app,event));

            % ---------- Forecast ----------
            uilabel(app.ForecastTab,'Position',[25 615 120 22],'Text','Forecast Method');
            app.ForecastMethodDropDown = uidropdown(app.ForecastTab,'Position',[25 585 190 30], ...
                'Items',{'Moving Average','Weighted Moving Average','Linear Regression'}, ...
                'Value','Moving Average');

            uilabel(app.ForecastTab,'Position',[240 615 120 22],'Text','Forecast Months');
            app.ForecastMonthsField = uieditfield(app.ForecastTab,'numeric','Position',[240 585 100 30], ...
                'Limits',[1 24],'RoundFractionalValues','on','Value',6);

            app.ForecastButton = uibutton(app.ForecastTab,'push','Position',[365 585 140 30], ...
                'Text','Generate Forecast','ButtonPushedFcn',@(src,event)forecastDemand(app));

            app.ForecastAxes = uiaxes(app.ForecastTab,'Position',[25 100 1070 450]);

            % ---------- Inventory ----------
            uilabel(app.InventoryTab,'Position',[25 615 120 22],'Text','Initial Stock');
            app.InitialStockField = uieditfield(app.InventoryTab,'numeric','Position',[25 585 110 30], ...
                'Limits',[0 Inf],'Value',500);

            uilabel(app.InventoryTab,'Position',[160 615 120 22],'Text','Restock Quantity');
            app.RestockField = uieditfield(app.InventoryTab,'numeric','Position',[160 585 120 30], ...
                'Limits',[0 Inf],'Value',300);

            uilabel(app.InventoryTab,'Position',[305 615 120 22],'Text','Lead Time (months)');
            app.LeadTimeField = uieditfield(app.InventoryTab,'numeric','Position',[305 585 110 30], ...
                'Limits',[0 24],'RoundFractionalValues','on','Value',1);

            app.InventoryButton = uibutton(app.InventoryTab,'push','Position',[445 585 150 30], ...
                'Text','Run Inventory Simulation','ButtonPushedFcn',@(src,event)simulateInventory(app));

            app.InventoryAxes = uiaxes(app.InventoryTab,'Position',[25 100 1070 450]);

            % ---------- Scenario ----------
            uilabel(app.ScenarioTab,'Position',[25 615 160 22],'Text','Demand Change (%)');
            app.DemandIncreaseField = uieditfield(app.ScenarioTab,'numeric','Position',[25 585 110 30], ...
                'Limits',[-90 200],'Value',10);

            uilabel(app.ScenarioTab,'Position',[160 615 140 22],'Text','Restock Quantity');
            app.ScenarioRestockField = uieditfield(app.ScenarioTab,'numeric','Position',[160 585 120 30], ...
                'Limits',[0 Inf],'Value',300);

            uilabel(app.ScenarioTab,'Position',[305 615 140 22],'Text','Lead Time (months)');
            app.ScenarioLeadTimeField = uieditfield(app.ScenarioTab,'numeric','Position',[305 585 110 30], ...
                'Limits',[0 24],'RoundFractionalValues','on','Value',1);

            app.ScenarioButton = uibutton(app.ScenarioTab,'push','Position',[440 585 140 30], ...
                'Text','Run Scenario','ButtonPushedFcn',@(src,event)runScenario(app));

            app.ScenarioAxes = uiaxes(app.ScenarioTab,'Position',[25 130 1070 410]);

            app.ScenarioResultLabel = uilabel(app.ScenarioTab,'Position',[25 80 1070 30], ...
                'Text','Run a scenario to compare demand.','FontWeight','bold');

            app.StatusLabel = uilabel(app.UIFigure,'Position',[25 15 1140 25], ...
                'Text','Ready.','FontWeight','bold');

            app.UIFigure.Visible = 'on';
            startup(app);
        end

        function loadProductDataAndRefresh(app)
            app.loadProductData();
            app.refreshProductUI();

            if ~isempty(app.ProductNames)
                app.ProductDropDown.Value = app.ProductNames{1};
                app.productChanged();
            end

            app.StatusLabel.Text = 'Product data reloaded from DemandCastData.mat.';
        end
    end
end
