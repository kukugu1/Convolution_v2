library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.constantes_pkg.all;

entity Convolution is
    generic(
        Data_length : integer := 128;
        Bias_length : integer := 8
    );
    Port( 
        clk, selector, rst      : in std_logic;
        AW_A, AR_B              : in std_logic;
        Bus_valid_Size          : in std_logic_vector(2 downto 0);
        Padding, kernel, Stride : in std_logic_vector(1 downto 0);
        CW_A, CR_B              : out std_logic;
        Data_in  : in std_logic_vector((Data_length*Bits)-1 downto 0); --1024 datos para 128 registros de 8 bits
        Bias     : in std_logic_vector(Bias_length-1 downto 0);
        data_out : out std_logic_vector((4224)-1 downto 0)
    );
end Convolution;

architecture Behavioral of Convolution is
signal EN_1, EN_1M, EN_1K, EN_2      : std_logic;
signal rst_RPS, rst_VD, CAP_RPS, SEL : std_logic;
signal rst_RSP, CAP_RSP, WAIT_0      : std_logic;
signal clk_EN_1M, clk_EN_1K          : std_logic;
signal Data_out_RPS                  : std_logic_vector(7 downto 0) := x"00";
signal Data_in_RSP                   : std_logic_vector(31 downto 0);
signal Salida_Mask_Adder_Tree        : std_logic_vector(21 downto 0);
signal kernel_in, matriz_in          : std_logic_vector(7 downto 0) := x"00";
signal Registros_kernel              : Data_array(0 to 26);
signal Registros_matriz              : Data_array(0 to 24);
signal Not_WAIT, clk_WAIT            : std_logic;
signal AdderTree_Enable, SR_Capture, VALID_OUT                : std_logic;
signal Registros_Kernel_Mask, Registros_Matriz_Mask           : Data_array(0 to 26);
signal Data_out_5x5, Data_out_4x4, Data_out_3x3, Data_out_2x2 : Vector_Array(0 to 0)(21 downto 0);

begin

    clk_EN_1M <= clk and EN_1M AND Not_WAIT;
    clk_EN_1K <= clk and EN_1K;
    EN_1      <= EN_1M OR EN_1K;
    Not_WAIT  <= NOT WAIT_0;
    
    CBI : entity work.Control_Bus_in
    generic map(
        Register_kernel_size => 27,
        matriz_size          => 128
    )
    port map(
        clk            => clk,
        selector       => selector,
        AW_A           => AW_A,
        Not_WAIT       => Not_WAIT,
        Bus_valid_Size => Bus_valid_Size,
        kernel         => kernel,
        Padding        => Padding,
        rst_RPS        => rst_RPS,
        rst_VD         => rst_VD,
        CAP            => CAP_RPS,
        SEL            => SEL,
        CW_A           => CW_A,
        EN_1K          => EN_1K,
        EN_1M          => EN_1M
    );
    
    Parallel_Serial_Register : entity work.Registro_paralelo_serie
    generic map(
        Data_length => Data_length,
        Pad_words   => 2,
        kernel_plus => 3,
        Pad_value   => '0'
    )
    port map(
        clk      => clk,
        enable   => EN_1,
        load     => CAP_RPS,
        rst      => rst_RPS,
        Data_in  => Data_in,
        Data_out => Data_out_RPS
    );
    
    Demux1 : entity work.Demux
    generic map(
        Data_length => 8
    )
    port map(
        sel      => SEL,
        entrada  => Data_out_RPS,
        salida_1 => matriz_in,
        salida_0 => kernel_in
    );

    Kernel_Registers : entity work.Registros_kernel
    generic map(
        Data_length => 8,
        NUM_REGS    => 27
    )    
    port map(
        clk      => clk_EN_1K,    
        rst      => '0',
        enable   => '1',
        Data_in  => kernel_in,
        Data_out => Registros_kernel
    );
    
    Matrix_Registers : entity work.Registros_Matriz
    generic map(
        Data_length    => 8,
        Matriz_size    => 135,
        ROW_LENGTH_FFD => 5,
        NUM_ROWS_FFD   => 5,
        KERNEL_SIZE    => 5
    )
    port map(
        clk      => clk_EN_1M,
        rst      => '0',
        enable   => '1',
        Data_in  => matriz_in,
        Data_out => Registros_matriz
    );
    
    VD : entity work.Valid_Data
    generic map(
        DELAY_AdderTree_Enable => 1,
        DELAY_VALID_OUT        => 8
    )
    port map(
        clk              => clk,
        rst              => rst_VD,
        enable           => EN_1M,
        Bus_valid_Size   => Bus_valid_Size,
        kernel           => kernel,
        Stride           => Stride,
        Padding          => Padding,
        SR_Capture       => SR_Capture,
        AdderTree_Enable => AdderTree_Enable,
        VALID_OUT        => VALID_OUT
    );
    
    Kernel_Mask : entity work.Mask_kernel
    generic map(
        NUM_REGS => 27 
    )
    port map(
        clk           => clk,
        load          => SR_Capture,    
        Tamano_kernel => kernel,
        Data_in       => Registros_kernel,
        Data_out      => Registros_Kernel_Mask
    );
    
    Matrix_Mask : entity work.Mask_Matriz
    generic map(
        NUM_REGS => 25
    )    
    port map(
        clk           => clk,    
        load          => SR_Capture,
        Tamano_kernel => kernel,
        Data_in       => Registros_matriz,
        Data_out      => Registros_Matriz_Mask
    );
    
    AdderTree : entity work.Adder_tree
    generic map(
        NUM_REGS => 27
    )
    port map(
        clk            => clk,
        load           => AdderTree_Enable,
        Data_in_kernel => Registros_Kernel_Mask,
        Data_in_matriz => Registros_Matriz_Mask,
        Data_out_5x5   => Data_out_5x5, 
        Data_out_4x4   => Data_out_4x4, 
        Data_out_3x3   => Data_out_3x3, 
        Data_out_2x2   => Data_out_2x2
    );            
    
    Adder_Tree_Mask : entity work.Mask_Adder_tree
    port map(
        Tamano_kernel => kernel,
        Data_out_5x5  => Data_out_5x5, 
        Data_out_4x4  => Data_out_4x4, 
        Data_out_3x3  => Data_out_3x3, 
        Data_out_2x2  => Data_out_2x2, 
        Data_out      => Salida_Mask_Adder_Tree
    );
    
    BaS : entity work.Bias_and_sum
    generic map(
        Data_in_length  => 22,
        Data_out_length => 32,
        Bias_length     => Bias_length 
    )
    port map(
        Bias     => Bias,
        Data_in  => Salida_Mask_Adder_Tree,
        Data_out => Data_in_RSP
    );
        
    CBO : entity work.Control_Bus_out
    port map(
        clk            => clk,
        VALID_OUT      => VALID_OUT,
        AR_B           => AR_B,
        Bus_valid_Size => Bus_valid_Size,
        Padding        => Padding,
        kernel         => kernel,
        Stride         => Stride,
        rst            => rst_RSP,
        CAP            => CAP_RSP,
        EN_2           => EN_2,
        CR_B           => CR_B,
        WAIT_0         => WAIT_0
    );

   Serial_Parallel_Register : entity work.Registro_serie_paralelo
    generic map(
        DATA_WIDTH  => 32,
        TOTAL_WIDTH => 32*132
    )
    port map(
        clk      => clk,
        rst      => rst_RSP,
        enable   => EN_2,
        load     => CAP_RSP,
        data_in  => Data_in_RSP,
        data_out => data_out
    );
    
end Behavioral;