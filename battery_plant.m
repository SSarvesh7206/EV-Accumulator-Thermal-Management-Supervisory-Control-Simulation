function battery_plant()
    V_oc=3.1; %Open Circuit Voltage
    Q_nom=4.5; %Nominal capacity=4.5Ah
    %Taking a 1-RC model of the cell
    R_0=0.012; %Ohmic resistance
    R_1=0.015; %Polarization resistance
    C_1=2000; %Polarization capacitance
    m=0.07;
    C_p=1020; %Specific heat capacity (J/kg*k)
    
    R_th=1.8; %Thermal resistance from the battery to the coolant (K/W)
    mdotC_p=70; %Heat capacity of the coolant in W/K
    T_in=25; %Coolant inlet temperature in celsius

    N_s=24; %Number of cells in series in a segment
    N_p=14; %Number of parallel combination of cells in series

    t=100; %Simulation time
    dt=0.01; %Time step
    time=0:dt:t;
    N=length(time); %Number of timesteps
    
    I_pack=zeros(1,N); %An array to store the values of current at all timesteps
    %Generating a very random, drastic current profile
    for i=1:N
        if time(i)<10
            I_pack(i)=40.5; %Aggressive 9C start
        elseif time(i)>=10 && time(i)<40
            I_pack(i)=22.5; %Acceleration at 5C
        elseif time(i)>=40 && time(i)<70
            I_pack(i)=5; %Low load cruise
        elseif time(i)<=70 && time(i)<73
            I_pack(i)=-13.5; %Regenerative braking at -3C
        else
            I_pack(i)=20; %High speed cruise
        end
    end
    
    %For cells in series,i.e, along the direction of 1 coolant flow line
    %Initialize the states of the cells that matter to us
    SoC=ones(N_s,N)*0.90; %Let's assume all cells begin at 90% SoC
    V_1=zeros(N_s,N); %Initially, transient capacitor voltage of all cells is zero
    T_cell=ones(N_s,N)*25; %Let the initial temperatures of all cells be the ambient 30 degree celsius
    T_coolant=zeros(N_s,1); 
    
    I_cell=I_pack/N_p; %The current along this line of cells in series is that of the total pack divided by the number of cells in series

    for j=1:N-1
        T_coolant_in=T_in;
        for k=1:N_s
            soc=SoC(k,j);
            v_1=V_1(k,j);
            T=T_cell(k,j);
            I=I_cell(j);
            Voc=V_oc+1.1*soc-0.5*soc*soc+0.5*soc*soc*soc; %Assuming this empirical relation for finding open circuit voltage
            V_t=Voc-I*R_0-v_1; %Voltage at the terminals of the cell
            Q_gen=I*I*R_0+I*v_1; 
            T_coolant(k)=T_coolant_in;
            Q_single=(T-T_coolant(k))/R_th; %Heat transferred from a cell in series to the coolant via convection
            Q_total=Q_single*N_p; %All cells that are in parallel with that cell will transfer the same amount of heat to the coolant
            T_coolant_in=T_coolant_in+(Q_total)/mdotC_p; %The temperature of the coolant increases as the coolant passes along the series arrangement
            dSoC_dt=-(I)/(3600*Q_nom); %The value of change in SoC per timestep
            SoC(k,j+1)=soc+(dSoC_dt)*dt;
            dv1_dt=-(v_1)/(R_1*C_1)+(I/C_1); %The value of change in V_1 per timestep according to the 1-RC model we are using
            V_1(k,j+1)=v_1+(dv1_dt)*dt;
            dT_dt=(Q_gen-Q_single)/(m*C_p); %The increase in temperature of cell per time step
            T_cell(k,j+1)=T+(dT_dt)*dt;
        end
    end
    %Visualization
    figure('Color', [1 1 1]);
    
    subplot(3,1,1);
    plot(time,I_pack,'LineWidth',1.5, 'Color', [0.85 0.33 0.1]);
    ylabel('Pack Current (A)');
    title('10S3P Pack Response Under Dynamic Load');
    grid on;
    
    subplot(3,1,2);
    plot(time,SoC(1,:)*100, 'LineWidth', 1.5, 'Color', [0 0.45 0.74]);
    ylabel('Cell 1 SoC (%)');
    grid on;
    
    subplot(3,1,3);
    hold on;
    plot(time,T_cell(1,:), 'LineWidth', 1.5, 'DisplayName', 'Node 1 (Inlet)');
    plot(time,T_cell(end,:), 'LineWidth', 1.5, 'LineStyle', '--', 'DisplayName', ['Node ' num2str(N_s) ' (Outlet)']);
    ylabel('Temperature (°C)');
    xlabel('Time (seconds)');
    legend('Location', 'best');
    grid on;
end