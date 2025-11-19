{\rtf1\ansi\ansicpg1252\cocoartf2761
\cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fswiss\fcharset0 Helvetica;}
{\colortbl;\red255\green255\blue255;}
{\*\expandedcolortbl;;}
\paperw11900\paperh16840\margl1440\margr1440\vieww11520\viewh8400\viewkind0
\pard\tx720\tx1440\tx2160\tx2880\tx3600\tx4320\tx5040\tx5760\tx6480\tx7200\tx7920\tx8640\pardirnatural\partightenfactor0

\f0\fs24 \cf0 module axi4_read_slave #(\
  parameter ADDR_WIDTH = 32,\
  parameter DATA_WIDTH = 32, \
  parameter ID_WIDTH = 4,)\
  (\
    input wire ARESETN,\
    input wire ACLK,\
    \
    //read address channel\
    input wire [ID_WIDTH - 1:0] ARID,\
    input wire [ADDR_WIDTH - 1:0] ARADDR,\
    input wire [7:0] ARLEN,\
    input wire [2:0] ARSIZE,\
    input wire [1:0] ARBURST,\
    input wire ARVALID,\
    output reg ARREADY,\
    \
    //read data channel\
    input wire [ID_WIDTH - 1:0] RID,\
    input wire [DATA_WIDTH - 1:0] RDATA,\
    input wire [1:0] RRESP, \
    input wire RLAST,\
    input wire RVALID,\
    output reg RREADY\
  );\
  \
  //simple internal memory\
  reg [DATA_WIDTH - 1:0] mem[0:15];\
  \
  //initializing the memory for simulation\
  integer i;\
  initial begin\
    for(i<0;i<16;i=i+1)\
      mem[i] = i * 32'h10 + 32'h1000;\
  end\
  \
  //internal control registers\
  reg[ADDR_WIDTH - 1:0] addr_reg\
  reg[7:0] burst_cnt;\
  reg[7:0] burst_len;\
  reg[ID_WIDTH - 1:0] id_reg;\
  reg active_read;\
  \
  //address acceptance\
  always @(posedge ACLK or negedge ARESETN)\
    begin \
      if(!ARESETN)\
        begin\
          ARREADY <= 0;\
          RVALID <= 0;\
          RLAST <= 0;\
          active_read <= 0;\
        end\
      else \
        begin\
          ARREADY <= 1'b0;\
          \
          //accept read address\
          if(ARVALID && !active_read) \
            begin\
              ARREADY <= 1'b1;\
              active_read <= 1'b1;\
              addr_reg <= ARADDR;\
              burst_len <= ARBURST;\
              id_reg <= ARID;\
              burst_cnt <= 0;\
            end\
          \
          //send data when active read\
          if(active_read)\
            begin\
              if(!RVALID || (RVALID && RREADY))\
                begin\
                  RVALID <= 1'b1;\
                  RID <= id_reg;\
                  RDATA <= mem[addr_reg[5:2]];\
                  RRESP <= 2'b00;\
                    \
                  //increment address if INCR burst\
                  if(ARBURST  == 2'b01)\
                    addr_reg <= addr_reg + (1<<ARSIZE);\
                  \
                  //check if last beat\
                  if(burst_cnt == burst_len) \
                    begin\
                      RLAST <= 1'b1;\
                      active_read <= !(RVALID && RREADY);\
                    end\
                  \
                  else \
                    begin\
                      RLAST <= 1'b0\
                      burst_cnt <= burst_cnt + 1;\
                    end\
                end\
            end\
          \
          //Clear RVALID and RLAST after last beat transfer\
          \
          if(RVALID && RREADY && RLAST)\
            begin\
              RVALID <= 1'b0;\
              RLAST <= 1'b0;\
              active_read <= 1'b0;\
            end\
        end\
    end\
  \
endmodule\
\
module axi4_read_master #(\
  parameter ADDR_WIDTH = 32,\
  parameter DATA_WIDTH = 32,\
  parameter ID_WIDTH = 4\
)(\
  input wire ACLK,\
  input wire ARESETN,\
  \
// Read address channel\
    output reg [ID_WIDTH-1:0]     ARID,\
    output reg [ADDR_WIDTH-1:0]   ARADDR,\
    output reg [7:0]              ARLEN,\
    output reg [2:0]              ARSIZE,\
    output reg [1:0]              ARBURST,\
    output reg                    ARVALID,\
    input  wire                   ARREADY,\
  \
      // Read data channel\
    input  wire [ID_WIDTH-1:0]    RID,\
    input  wire [DATA_WIDTH-1:0]  RDATA,\
    input  wire [1:0]             RRESP,\
    input  wire                   RLAST,\
    input  wire                   RVALID,\
    output reg                    RREADY\
);\
  \
  typedef enum logic [1:0] \{IDLE,ADDR,READ\} state_t;\
  state_t state, next_state;\
  en\
  always @(posedge ACLK or negedge ARESETN) \
    begin\
      if(!ARESETN)\
        state <= IDLE;\
      else \
        state <= next_state;\
    end\
  \
  always @(*)\
    begin\
      next_state = state;\
      case(state)\
        IDLE: if(ARESETN) next_state = ADDR;\
        ADDR: if(ARREADY) next_state = READ;\
        READ: if(RVALID && RREADY && RLAST) next_state = IDLE;\
      endcase\
    end\
  \
  always @(posedge ACLK or negedge ARESETN)\
    begin\
      if(!ARESETN) \
        begin\
          ARID <= 0;\
          ARADDR <= 0;\
          ARLEN <= 0;\
          ARSIZE <= 3'd2;\
          ARBURST <= 2'b01;\
          ARVALID <= 0;\
          RREADY <= 0;\
        end\
      \
      else \
        begin\
          case(state)\
            IDLE: begin\
              ARID <= 4'h1;\
              ARADDR <= 32'h0000_0000;\
              ARLEN <= 8'd3;\
              ARVALID <= 1'b1;\
            end\
            \
            ADDR: begin\
              if(ARREADY) ARVALID <= 1'b0;\
            end \
            \
            READ: begin\
              RREADY <= 1'b1;\
              if(RVALID) begin\
                $display("Master recieved RDATA = %h(RID=%0d, RRESP=%b, RLAST=%b)", RDATA, RID, RRESP, RLAST);\
                if(RLAST)  READY = 1'b0;\
              end\
            end\
          endcase\
        end\
    end\
  \
endmodule\
\
module axi4_read_top;\
    reg ACLK, ARESETN;\
\
    // Channel wires\
    wire [3:0]  ARID;\
    wire [31:0] ARADDR;\
    wire [7:0]  ARLEN;\
    wire [2:0]  ARSIZE;\
    wire [1:0]  ARBURST;\
    wire        ARVALID, ARREADY;\
    wire [3:0]  RID;\
    wire [31:0] RDATA;\
    wire [1:0]  RRESP;\
    wire        RLAST, RVALID, RREADY;\
\
    // Clock generation\
    initial begin\
        ACLK = 0;\
        forever #5 ACLK = ~ACLK;\
    end\
\
    // Reset\
    initial begin\
        ARESETN = 0;\
        #15 ARESETN = 1;\
    end\
\
    // Instantiate master and slave\
    axi4_read_master u_master (\
        .ACLK(ACLK), .ARESETN(ARESETN),\
        .ARID(ARID), .ARADDR(ARADDR), .ARLEN(ARLEN), .ARSIZE(ARSIZE), .ARBURST(ARBURST),\
        .ARVALID(ARVALID), .ARREADY(ARREADY),\
        .RID(RID), .RDATA(RDATA), .RRESP(RRESP),\
        .RLAST(RLAST), .RVALID(RVALID), .RREADY(RREADY)\
    );\
\
    axi4_read_slave u_slave (\
        .ACLK(ACLK), .ARESETN(ARESETN),\
        .ARID(ARID), .ARADDR(ARADDR), .ARLEN(ARLEN), .ARSIZE(ARSIZE), .ARBURST(ARBURST),\
        .ARVALID(ARVALID), .ARREADY(ARREADY),\
        .RID(RID), .RDATA(RDATA), .RRESP(RRESP),\
        .RLAST(RLAST), .RVALID(RVALID), .RREADY(RREADY)\
    );\
\
    initial begin\
        #300 $finish;\
    end\
endmodule\
}